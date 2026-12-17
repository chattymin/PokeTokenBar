import SQLite3
import XCTest
@testable import PokeTokenBar

/// Hermes stores usage per session, not per call. These tests pin the per-day split of a
/// session total by assistant messages (see `LocalAdditionalUsageReader.hermesDatabaseEntries`).
final class HermesDailyAttributionTests: XCTestCase {
    private var temporaryDirectory: URL!
    private var database: URL { temporaryDirectory.appendingPathComponent("state.db") }

    /// Writer-shaped subset of Hermes' `sessions` / `messages` DDL
    /// (`persistence/sqlite/_schema_ddl.py`), including the compaction flags.
    private let currentSchema = """
        CREATE TABLE sessions (
            id TEXT PRIMARY KEY, source TEXT NOT NULL DEFAULT 'cli', model TEXT, billing_provider TEXT,
            started_at REAL NOT NULL, ended_at REAL, message_count INTEGER DEFAULT 0,
            input_tokens INTEGER DEFAULT 0, output_tokens INTEGER DEFAULT 0,
            cache_read_tokens INTEGER DEFAULT 0, cache_write_tokens INTEGER DEFAULT 0,
            reasoning_tokens INTEGER DEFAULT 0, estimated_cost_usd REAL, actual_cost_usd REAL,
            last_activity_at REAL, api_call_count INTEGER DEFAULT 0
        );
        CREATE TABLE messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT, session_id TEXT NOT NULL REFERENCES sessions(id),
            role TEXT NOT NULL, content TEXT, timestamp REAL NOT NULL, token_count INTEGER,
            active INTEGER NOT NULL DEFAULT 1, compacted INTEGER NOT NULL DEFAULT 0
        );
        CREATE INDEX idx_messages_session ON messages(session_id, timestamp);
        """

    override func setUpWithError() throws {
        temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("PokeTokenBar-HermesDailyAttributionTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: temporaryDirectory)
        temporaryDirectory = nil
    }

    // MARK: Reader

    func testSplitsSessionTotalsByAssistantMessagesPerLocalDay() throws {
        let day1 = try localDate(2026, 1, 2, hour: 10)
        let day2 = try localDate(2026, 1, 3, hour: 9)
        try execute(currentSchema + """
            INSERT INTO sessions (id, model, started_at, input_tokens, output_tokens, cache_read_tokens,
                                  cache_write_tokens, reasoning_tokens, estimated_cost_usd, actual_cost_usd)
            VALUES ('s', 'gpt-5', \(day1.timeIntervalSince1970 - 60), 100, 50, 7, 3, 10, 9, 4);
            INSERT INTO messages (session_id, role, timestamp) VALUES
                ('s', 'user', \(day1.timeIntervalSince1970 - 1)),
                ('s', 'assistant', \(day1.timeIntervalSince1970)),
                ('s', 'user', \(day2.timeIntervalSince1970 - 1)),
                ('s', 'assistant', \(day2.timeIntervalSince1970)),
                ('s', 'tool', \(day2.timeIntervalSince1970 + 1)),
                ('s', 'assistant', \(day2.timeIntervalSince1970 + 600)),
                ('s', 'assistant', \(day2.timeIntervalSince1970 + 7200));
            """)

        let entries = try hermesEntries(since: localDate(2026, 1, 1, hour: 0))

        let key1 = dayKey(day1), key2 = dayKey(day2)
        XCTAssertEqual(Set(entries.map(\.id)), ["hermes|s|\(key1)", "hermes|s|\(key2)"])
        let first = try XCTUnwrap(entries.first { $0.localDay == key1 })
        let second = try XCTUnwrap(entries.first { $0.localDay == key2 })
        // Weights 1 : 3. Output includes reasoning (50 + 10).
        XCTAssertEqual([first.input, second.input], [25, 75])
        XCTAssertEqual([first.output, second.output], [15, 45])
        // Largest remainder: 7 → 1.75 / 5.25 and 3 → 0.75 / 2.25 give the spare unit to day 1.
        XCTAssertEqual([first.cacheRead, second.cacheRead], [2, 5])
        XCTAssertEqual([first.cacheWrite, second.cacheWrite], [1, 2])
        XCTAssertEqual(first.total + second.total, 100 + 60 + 7 + 3, "the split keeps the session total")
        XCTAssertEqual(try XCTUnwrap(first.explicitCost), 1, accuracy: 1e-9)
        XCTAssertEqual(try XCTUnwrap(second.explicitCost), 3, accuracy: 1e-9)
        // A day share is dated at that day's first assistant message.
        XCTAssertEqual(first.date, day1)
        XCTAssertEqual(second.date, day2)
        // Cost provenance is unchanged by the split: actual cost stays source, never repriced.
        XCTAssertEqual(LocalUsageReader.daily(entries: [second], localDay: key2)?.costCoverage, .source)
    }

    /// Compaction archives the original row (`active=0, compacted=1`) and re-inserts a carried copy
    /// with the same timestamp. Counting rows would weight a day once per compaction generation.
    func testCompactionCopiesCountAsOneMessage() throws {
        let day1 = try localDate(2026, 1, 2, hour: 10)
        let day2 = try localDate(2026, 1, 3, hour: 10)
        try execute(currentSchema + """
            INSERT INTO sessions (id, model, started_at, input_tokens)
            VALUES ('s', 'gpt-5', \(day1.timeIntervalSince1970), 100);
            INSERT INTO messages (session_id, role, timestamp, active, compacted) VALUES
                ('s', 'assistant', \(day1.timeIntervalSince1970), 0, 1),
                ('s', 'assistant', \(day1.timeIntervalSince1970), 0, 0),
                ('s', 'assistant', \(day1.timeIntervalSince1970), 1, 0),
                ('s', 'assistant', \(day2.timeIntervalSince1970), 1, 0);
            """)

        let entries = try hermesEntries(since: localDate(2026, 1, 1, hour: 0))

        XCTAssertEqual(entries.first { $0.localDay == dayKey(day1) }?.input, 50)
        XCTAssertEqual(entries.first { $0.localDay == dayKey(day2) }?.input, 50)
    }

    /// The old reader required `started_at` inside the scan window, so a session started before it
    /// lost all of its recent use. Older stores have no `last_activity_at`; a recent assistant
    /// message alone must pick the session. Days before the window keep their share, so the
    /// visible day gets only its own part, not the whole history.
    func testSessionStartedBeforeWindowCountsOnlyItsRecentShare() throws {
        let old = try localDate(2025, 11, 1, hour: 10)
        let recent = try localDate(2026, 1, 3, hour: 10)
        try execute("""
            CREATE TABLE sessions (
                id TEXT PRIMARY KEY, model TEXT, billing_provider TEXT, started_at REAL NOT NULL,
                ended_at REAL, message_count INTEGER, input_tokens INTEGER, output_tokens INTEGER,
                cache_read_tokens INTEGER, cache_write_tokens INTEGER, reasoning_tokens INTEGER,
                estimated_cost_usd REAL, actual_cost_usd REAL
            );
            CREATE TABLE messages (
                id INTEGER PRIMARY KEY, session_id TEXT NOT NULL, role TEXT NOT NULL,
                content TEXT, timestamp REAL NOT NULL, token_count INTEGER
            );
            INSERT INTO sessions VALUES
                ('long', 'gpt-5', 'openai', \(old.timeIntervalSince1970), NULL, 4, 1000, 0, 0, 0, 0, NULL, NULL),
                ('stale', 'gpt-5', 'openai', \(old.timeIntervalSince1970), NULL, 1, 999, 0, 0, 0, 0, NULL, NULL);
            INSERT INTO messages (session_id, role, timestamp) VALUES
                ('long', 'assistant', \(old.timeIntervalSince1970)),
                ('long', 'assistant', \(old.timeIntervalSince1970 + 60)),
                ('long', 'assistant', \(old.timeIntervalSince1970 + 120)),
                ('long', 'assistant', \(recent.timeIntervalSince1970)),
                ('stale', 'assistant', \(old.timeIntervalSince1970));
            """)

        let entries = try hermesEntries(since: localDate(2026, 1, 1, hour: 0))

        XCTAssertEqual(entries.map(\.id), ["hermes|long|\(dayKey(recent))"],
                       "an idle session that started before the window stays out")
        XCTAssertEqual(entries.first?.input, 250, "1 of the session's 4 assistant messages")
    }

    func testSessionPickedByLastActivityStillDropsDaysBeforeTheWindow() throws {
        let old = try localDate(2025, 12, 1, hour: 10)
        try execute(currentSchema + """
            INSERT INTO sessions (id, model, started_at, input_tokens, last_activity_at)
            VALUES ('s', 'gpt-5', \(old.timeIntervalSince1970), 100, \(Date().timeIntervalSince1970));
            INSERT INTO messages (session_id, role, timestamp) VALUES ('s', 'assistant', \(old.timeIntervalSince1970));
            """)

        XCTAssertEqual(try hermesEntries(since: localDate(2026, 1, 1, hour: 0)).count, 0,
                       "picking a session must not move its old usage into the window")
    }

    func testSessionWithoutAssistantMessagesKeepsTheStartedAtEntry() throws {
        let start = try localDate(2026, 1, 2, hour: 10)
        try execute(currentSchema + """
            INSERT INTO sessions (id, model, started_at, input_tokens, output_tokens)
            VALUES ('s', 'gpt-5', \(start.timeIntervalSince1970), 10, 5);
            INSERT INTO messages (session_id, role, timestamp) VALUES ('s', 'user', \(start.timeIntervalSince1970 + 5));
            """)

        let entries = try hermesEntries(since: localDate(2026, 1, 1, hour: 0))

        XCTAssertEqual(entries.map(\.id), ["hermes|s"])
        XCTAssertEqual(entries.first?.total, 15)
        XCTAssertEqual(entries.first?.date, start)
    }

    func testHugeSessionTotalsSplitWithoutTrapping() throws {
        let day1 = try localDate(2026, 1, 2, hour: 10)
        let day2 = try localDate(2026, 1, 3, hour: 10)
        let maxInt = "9223372036854775807"
        try execute(currentSchema + """
            INSERT INTO sessions (id, model, started_at, input_tokens, output_tokens, reasoning_tokens)
            VALUES ('s', 'gpt-5', \(day1.timeIntervalSince1970), \(maxInt), \(maxInt), \(maxInt));
            INSERT INTO messages (session_id, role, timestamp) VALUES
                ('s', 'assistant', \(day1.timeIntervalSince1970)),
                ('s', 'assistant', \(day2.timeIntervalSince1970)),
                ('s', 'assistant', \(day2.timeIntervalSince1970 + 1));
            """)

        let entries = try hermesEntries(since: localDate(2026, 1, 1, hour: 0))

        let cap = LocalUsageReader.maxParsedTokenValue
        XCTAssertEqual(entries.reduce(0) { $0 + $1.input }, cap)
        XCTAssertEqual(entries.reduce(0) { $0 + $1.output }, cap * 2)
    }

    func testApportionKeepsTheTotalAndBreaksTiesTowardEarlierDays() {
        XCTAssertEqual(LocalAdditionalUsageReader.apportion(10, weights: [1, 1, 1]), [4, 3, 3])
        XCTAssertEqual(LocalAdditionalUsageReader.apportion(7, weights: [1, 3]), [2, 5])
        XCTAssertEqual(LocalAdditionalUsageReader.apportion(0, weights: [2, 5]), [0, 0])
        XCTAssertEqual(LocalAdditionalUsageReader.apportion(9, weights: [0, 0]), [0, 0])
        let cap = LocalUsageReader.maxParsedTokenValue * 2
        let parts = LocalAdditionalUsageReader.apportion(cap, weights: [3, 100_000, 7])
        XCTAssertEqual(parts.reduce(0, +), cap)
    }

    // MARK: Cache and provider

    /// The in-memory cache replaces `.hermes` on every scan. Both id shapes coexist across a
    /// session's life (`hermes|<id>` before its first assistant message, `hermes|<id>|<day>` after),
    /// and a day's share shrinks as later days add messages, so a keep-max merge with the previous
    /// scan would double count. Steps the clock past the 30 s entry to reach the second scan.
    func testCacheRescanReplacesEarlierSessionEntriesWithoutDoubleCounting() async throws {
        let now = Date()
        let calendar = Calendar.current
        let today = max(calendar.startOfDay(for: now), now.addingTimeInterval(-120))
        let yesterday = calendar.startOfDay(for: now).addingTimeInterval(-12 * 3_600)
        let clockTime = ClockBox(now)
        let cache = LocalAdditionalUsageCache(
            hermesRootsOverride: [database], clock: { clockTime.value })
        let provider = LocalHermesProvider(cache: cache)
        try execute(currentSchema + """
            INSERT INTO sessions (id, model, started_at, input_tokens, actual_cost_usd)
            VALUES ('s', 'gpt-5', \(yesterday.timeIntervalSince1970 - 60), 100, 0);
            """)

        // Scan 1: no assistant message yet → the started_at entry.
        var entries = await cache.entries(for: .hermes)
        XCTAssertEqual(entries.map(\.id), ["hermes|s"])

        // Scan 2: one assistant message yesterday → the day id replaces the session id.
        try execute("INSERT INTO messages (session_id, role, timestamp) VALUES ('s', 'assistant', \(yesterday.timeIntervalSince1970));")
        clockTime.value = now.addingTimeInterval(31)
        entries = await cache.entries(for: .hermes)
        XCTAssertEqual(entries.map(\.id), ["hermes|s|\(dayKey(yesterday))"])
        XCTAssertEqual(entries.reduce(0) { $0 + $1.total }, 100)

        // Scan 3: three more today and the session grew to 200 → yesterday's share drops to 50.
        try execute("""
            UPDATE sessions SET input_tokens = 200 WHERE id = 's';
            INSERT INTO messages (session_id, role, timestamp) VALUES
                ('s', 'assistant', \(today.timeIntervalSince1970)),
                ('s', 'assistant', \(today.timeIntervalSince1970 + 1)),
                ('s', 'assistant', \(today.timeIntervalSince1970 + 2));
            """)
        clockTime.value = now.addingTimeInterval(62)
        entries = await cache.entries(for: .hermes)
        XCTAssertEqual(entries.reduce(0) { $0 + $1.total }, 200, "the session total, not old + new shares")
        XCTAssertEqual(entries.first { $0.localDay == dayKey(yesterday) }?.total, 50)

        let daily = try await provider.fetchDaily()
        XCTAssertEqual(daily?.totalTokens, 150, "today's share reaches the provider's daily total")
    }

    // MARK: Helpers

    private final class ClockBox: @unchecked Sendable {
        var value: Date
        init(_ value: Date) { self.value = value }
    }

    private func hermesEntries(since: Date) throws -> [LocalUsageReader.Entry] {
        LocalAdditionalUsageReader.hermesEntries(modifiedSince: since, roots: [database])
    }

    private func localDate(_ year: Int, _ month: Int, _ day: Int, hour: Int) throws -> Date {
        try XCTUnwrap(Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: hour)))
    }

    private func dayKey(_ date: Date) -> String {
        LocalUsageReader.localDayFormatter().string(from: date)
    }

    private func execute(_ sql: String) throws {
        var handle: OpaquePointer?
        XCTAssertEqual(sqlite3_open(database.path, &handle), SQLITE_OK)
        guard let handle else { throw NSError(domain: "SQLite", code: 1) }
        defer { sqlite3_close(handle) }
        var errorMessage: UnsafeMutablePointer<CChar>?
        let result = sqlite3_exec(handle, sql, nil, nil, &errorMessage)
        let message = errorMessage.map { String(cString: $0) }
        sqlite3_free(errorMessage)
        XCTAssertEqual(result, SQLITE_OK, message ?? "SQLite statement failed")
        if result != SQLITE_OK { throw NSError(domain: "SQLite", code: Int(result)) }
    }
}
