import XCTest
@testable import PokeTokenBar

private struct NoLimitsForGjc: ClaudeLimitsProviding {
    func fetch(allowKeychainPrompt: Bool) async throws -> LimitStatus { throw LimitsError.keychainInteractionNotAllowed }
}
private struct NoCodexLimitsForGjc: CodexLimitsProviding {
    func fetch() async throws -> CodexRateLimitStatus? { nil }
}
private struct NoStatusForGjc: ProviderStatusProviding {
    func fetch() async -> [String: ProviderStatus] { [:] }
}

/// GJC (gajae-code) session parsing. Fixtures are sanitized copies of the shape written by the
/// gajae-code v0.22.5 session writer: a `{"type":"session","version":5}` header, then
/// `type:"message"` entries whose assistant `message` carries `usage`
/// (`input`/`output`/`cacheRead`/`cacheWrite`/`totalTokens`/`cttl`/`cost`) and a millisecond
/// `timestamp`. Paths mirror `sessions/v2-<scope>/<ts>_<uuid>.jsonl` and subagent files in the
/// sibling `<ts>_<uuid>/` folder.
final class GjcUsageTests: XCTestCase {
    private var root: URL!
    private var scope: URL!
    private var cacheFile: URL!

    override func setUpWithError() throws {
        let base = FileManager.default.temporaryDirectory
            .appendingPathComponent("ptb-gjc-\(UUID().uuidString)")
        root = base.appendingPathComponent("sessions")
        scope = root.appendingPathComponent("v2-scopeaaaa")
        try FileManager.default.createDirectory(at: scope, withIntermediateDirectories: true)
        cacheFile = base.appendingPathComponent("usage-cache.json")
    }

    override func tearDown() {
        try? FileManager.default.removeItem(at: root.deletingLastPathComponent())
    }

    private let sessionName = "2026-07-03T01-00-00-000Z_01a2b3c4-0000-7000-8000-000000000001"

    private let sessionJSONL = """
    {"type":"session","version":5,"starredPatchVersion":1,"id":"01a2b3c4-0000-7000-8000-000000000001","timestamp":"2026-07-03T01:00:00.000Z","cwd":"/Users/x/Proj"}
    {"type":"model_change","id":"aa000001","parentId":null,"timestamp":"2026-07-03T01:00:01.000Z","model":"anthropic/claude-opus-5-5"}
    {"type":"message","id":"bb000001","parentId":"aa000001","timestamp":"2026-07-03T01:00:05.000Z","message":{"role":"user","content":[{"type":"text","text":"hi"}],"timestamp":1783040405000}}
    {"type":"message","id":"cc000001","parentId":"bb000001","timestamp":"2026-07-03T01:00:10.000Z","message":{"role":"assistant","content":[{"type":"text","text":"hello"}],"api":"anthropic-messages","provider":"anthropic","model":"claude-opus-5-5","responseId":"msg_x1","usage":{"input":100,"output":10,"cacheRead":600,"cacheWrite":40,"totalTokens":750,"cttl":{"ephemeral5m":0,"ephemeral1h":40},"cost":{"input":0.001,"output":0.002,"cacheRead":0.002,"cacheWrite":0.0,"total":0.005}},"stopReason":"toolUse","timestamp":1783040410000}}
    {"type":"message","id":"dd000001","parentId":"cc000001","timestamp":"2026-07-03T01:00:12.000Z","message":{"role":"toolResult","toolCallId":"t1","content":[{"type":"text","text":"ok"}],"timestamp":1783040412000}}
    {"type":"message","id":"ee000001","parentId":"dd000001","timestamp":"2026-07-03T01:01:00.000Z","message":{"role":"assistant","content":[],"api":"openai-codex-responses","provider":"openai-codex","model":"gpt-5.5","usage":{"input":5,"output":7,"cacheRead":0,"cacheWrite":3,"totalTokens":15,"cost":{"input":0,"output":0,"cacheRead":0,"cacheWrite":0,"total":0}},"stopReason":"stop","timestamp":1783040460000}}
    {"type":"message","id":"ff000001","parentId":"ee000001","timestamp":"2026-07-03T01:01:10.000Z","message":{"role":"assistant","content":[],"model":"gpt-5.5","usage":{"input":9,"output":1,"cacheRead":0,"cacheWrite":0,"totalTokens":10,"cost":{"total":0}},"stopReason":"error","timestamp":1783040470000}}
    {"type":"message","id":"ff000002","parentId":"ee000001","timestamp":"2026-07-03T01:01:20.000Z","message":{"role":"assistant","content":[],"model":"gpt-5.5","usage":{"input":9,"output":1,"cacheRead":0,"cacheWrite":0,"totalTokens":10,"cost":{"total":0}},"stopReason":"aborted","timestamp":1783040480000}}
    {"type":"compaction","id":"gg000001","parentId":"ee000001","timestamp":"2026-07-03T01:02:00.000Z","summary":"s","firstKeptEntryId":"ee000001","tokensBefore":800}
    {"type":"custom","customType":"tool_execution_start","timestamp":"2026-07-03T01:02:05.000Z"}
    """

    private func writeSession(_ text: String? = nil, name: String? = nil, in dir: URL? = nil) throws -> URL {
        let url = (dir ?? scope).appendingPathComponent((name ?? sessionName) + ".jsonl")
        try (text ?? sessionJSONL).write(to: url, atomically: true, encoding: .utf8)
        return url
    }

    private var epoch: Date { Date(timeIntervalSince1970: 0) }

    // MARK: Line mapping

    func testParseAssistantUsageMapping() throws {
        let url = try writeSession()
        let entries = try XCTUnwrap(LocalUsageReader.parseGjcFile(url, fmt: LocalUsageReader.localDayFormatter()))
        XCTAssertEqual(entries.count, 2, "two assistant usage lines; user/toolResult/error/aborted/compaction skipped")
        let byModel = Dictionary(uniqueKeysWithValues: entries.map { ($0.model, $0) })

        let opus = try XCTUnwrap(byModel["claude-opus-5-5"])
        XCTAssertEqual([opus.input, opus.output, opus.cacheRead, opus.cacheWrite], [100, 10, 600, 40])
        XCTAssertEqual(opus.total, 750, "cttl is a breakdown of cacheWrite, not an extra bucket")
        XCTAssertEqual(opus.explicitCost, 0.005)
        XCTAssertEqual(opus.costIsEstimate, true, "usage.cost is GJC's price-table estimate")
        XCTAssertEqual(opus.id, "gjc|cc000001|1783040410000")

        let gpt = try XCTUnwrap(byModel["gpt-5.5"])
        XCTAssertEqual(gpt.total, 15)
        XCTAssertEqual(gpt.explicitCost, 0, "an explicit zero is kept, not dropped to a price-table guess")
    }

    func testUnreadableFileYieldsNilAndDoesNotHideSiblings() throws {
        let garbage = scope.appendingPathComponent("garbage.jsonl")
        try Data([0xFF, 0xFE, 0x41, 0x42]).write(to: garbage)
        XCTAssertNil(LocalUsageReader.parseGjcFile(garbage, fmt: LocalUsageReader.localDayFormatter()))
        _ = try writeSession()
        let entries = LocalUsageReader.gjcEntries(modifiedSince: epoch, roots: [root])
        XCTAssertEqual(entries.count, 2)
    }

    // MARK: Cross-file identity

    /// `SessionManager.fork()` writes a new `<ts>_<uuid>.jsonl` with a new header
    /// (`parentSession`) and copies the source entries verbatim. A file-scoped id would count the
    /// copied assistant turns twice.
    func testForkCopyInAnotherFileIsCountedOnce() async throws {
        _ = try writeSession()
        let forkHeader = #"{"type":"session","version":5,"id":"01a2b3c4-0000-7000-8000-000000000002","timestamp":"2026-07-03T02:00:00.000Z","cwd":"/Users/x/Proj","parentSession":"01a2b3c4-0000-7000-8000-000000000001"}"#
        let body = sessionJSONL.split(separator: "\n").dropFirst().joined(separator: "\n")
        let added = #"{"type":"message","id":"hh000001","parentId":"ee000001","timestamp":"2026-07-03T02:00:10.000Z","message":{"role":"assistant","content":[],"model":"gpt-5.5","usage":{"input":1,"output":2,"cacheRead":3,"cacheWrite":4,"totalTokens":10,"cost":{"total":0.001}},"stopReason":"stop","timestamp":1783044010000}}"#
        _ = try writeSession([forkHeader, body, added].joined(separator: "\n"),
                             name: "2026-07-03T02-00-00-000Z_01a2b3c4-0000-7000-8000-000000000002")

        let direct = LocalUsageReader.gjcEntries(modifiedSince: epoch, roots: [root])
        XCTAssertEqual(direct.count, 3, "two copied turns fold; the fork's own turn counts")
        XCTAssertEqual(direct.reduce(0) { $0 + $1.total }, 750 + 15 + 10)

        let cached = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile)
            .gjcEntries(modifiedSince: epoch)
        XCTAssertEqual(cached.reduce(0) { $0 + $1.total }, 750 + 15 + 10, "cache path folds the copy too")
    }

    /// Subagent transcripts (`<session>/<n>-<Name>.jsonl`, task executor) are not folded into the
    /// parent, so they count. Two sessions may each have a `0-Review.jsonl`; entries without a
    /// message timestamp fall back to a file key that keeps the parent folder.
    func testSubagentFilesCountAndFallbackIdsDoNotCollide() async throws {
        _ = try writeSession()
        let subA = scope.appendingPathComponent(sessionName)
        let subB = scope.appendingPathComponent("2026-07-03T03-00-00-000Z_01a2b3c4-0000-7000-8000-000000000003")
        for dir in [subA, subB] { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true) }
        let noStamp = #"{"type":"message","id":"ad000001","timestamp":"2026-07-03T01:05:00.000Z","message":{"role":"assistant","model":"claude-sonnet-5","usage":{"input":7,"output":3,"cacheRead":0,"cacheWrite":0,"totalTokens":10},"stopReason":"stop"}}"#
        _ = try writeSession(noStamp, name: "0-Review", in: subA)
        _ = try writeSession(noStamp, name: "0-Review", in: subB)

        let cache = LocalUsageCache(gjcRoots: [root], fileURL: cacheFile)
        let entries = await cache.gjcEntries(modifiedSince: epoch)
        XCTAssertEqual(entries.count, 4, "2 parent + 2 subagent files with the same entry id")
        XCTAssertEqual(entries.reduce(0) { $0 + $1.total }, 750 + 15 + 20)

        let again = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile).gjcEntries(modifiedSince: epoch)
        XCTAssertEqual(again.count, 4, "identical after the disk snapshot round-trip")
    }

    /// Dot-prefixed `.jsonl` files are in-flight staging copies (`isSessionTranscriptFileName`),
    /// and `.gjc-managed-session-internal` holds import staging; neither is a session of its own.
    func testHiddenStagingFilesAreSkipped() async throws {
        _ = try writeSession()
        _ = try writeSession(name: ".\(sessionName).restore")
        let internalDir = root.appendingPathComponent(".gjc-managed-session-internal/import-staging")
        try FileManager.default.createDirectory(at: internalDir, withIntermediateDirectories: true)
        let other = sessionJSONL.replacingOccurrences(of: "1783040410000", with: "1783040410001")
        _ = try writeSession(other, name: "staged", in: internalDir)

        XCTAssertEqual(LocalUsageReader.gjcEntries(modifiedSince: epoch, roots: [root]).count, 2)
        let cached = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile).gjcEntries(modifiedSince: epoch)
        XCTAssertEqual(cached.count, 2)
    }

    // MARK: Cache

    func testAppendedLineInvalidatesTheBlob() async throws {
        let url = try writeSession()
        let initial = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile).gjcEntries(modifiedSince: epoch)
        XCTAssertEqual(initial.count, 2)
        let added = #"{"type":"message","id":"ii000001","timestamp":"2026-07-03T01:03:00.000Z","message":{"role":"assistant","model":"gpt-5.5","usage":{"input":2,"output":2,"cacheRead":0,"cacheWrite":0,"totalTokens":4},"stopReason":"stop","timestamp":1783040580000}}"#
        try (sessionJSONL + "\n" + added).write(to: url, atomically: true, encoding: .utf8)
        let appended = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile).gjcEntries(modifiedSince: epoch)
        XCTAssertEqual(appended.count, 3)
    }

    /// A cache written before GJC support (current keys, no `gjc`) still loads and GJC parses fresh.
    func testCacheLoadsSnapshotWithoutGjcKey() async throws {
        let legacy = """
        {"claude":{},"codex":{},"codexSessionIDs":{},"gemini":{},"grok":{},"pi":{},"omp":{},"omo":{},"kimi":{},
         "codexParserVersion":4,"codexSessionIndexVersion":2,"grokParserVersion":1,"piParserVersion":3,
         "ompParserVersion":2,"omoParserVersion":1,"kimiParserVersion":1}
        """
        try legacy.write(to: cacheFile, atomically: true, encoding: .utf8)
        _ = try writeSession()
        let entries = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile).gjcEntries(modifiedSince: epoch)
        XCTAssertEqual(entries.count, 2, "a snapshot from before GJC support still loads")
    }

    /// Blobs saved under another `gjcParserVersion` are dropped, not reused. The control run keeps
    /// the current version and proves the tampered blob would otherwise be served.
    func testParserVersionMismatchDropsSavedBlobs() async throws {
        _ = try writeSession()
        _ = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile).gjcEntries(modifiedSince: epoch)

        func tamperedSnapshot(version: Int) throws {
            let raw = try Data(contentsOf: cacheFile)
            let data = (try? (raw as NSData).decompressed(using: .zlib) as Data) ?? raw
            var snap = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [String: Any])
            var gjc = try XCTUnwrap(snap["gjc"] as? [String: Any])
            for (key, value) in gjc {
                var blob = try XCTUnwrap(value as? [String: Any])
                var entries = try XCTUnwrap(blob["entries"] as? [[String: Any]])
                for i in entries.indices { entries[i]["input"] = 1_000_000 }
                blob["entries"] = entries
                gjc[key] = blob
            }
            snap["gjc"] = gjc
            snap["gjcParserVersion"] = version
            try JSONSerialization.data(withJSONObject: snap).write(to: cacheFile)
        }

        try tamperedSnapshot(version: 1)
        let reused = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile).gjcEntries(modifiedSince: epoch)
        XCTAssertTrue(reused.contains { $0.input == 1_000_000 }, "control: a current-version blob is reused")

        try tamperedSnapshot(version: 0)
        let reparsed = await LocalUsageCache(gjcRoots: [root], fileURL: cacheFile).gjcEntries(modifiedSince: epoch)
        XCTAssertEqual(reparsed.reduce(0) { $0 + $1.total }, 750 + 15, "stale-version blobs are re-parsed")
    }

    // MARK: Roots

    func testRootsCoverDefaultAndAgentDirOverrideWithoutPi() {
        let home = URL(fileURLWithPath: "/tmp/ptb-gjc-home")
        XCTAssertEqual(LocalUsageReader.computeGjcSessionRoots(agentDirValue: nil, home: home).map(\.path),
                       [home.appendingPathComponent(".gjc/agent/sessions").path])
        let roots = LocalUsageReader.computeGjcSessionRoots(agentDirValue: "~/gjc-agent", home: home)
        XCTAssertEqual(roots.map(\.path), [
            home.appendingPathComponent(".gjc/agent/sessions").path,
            URL(fileURLWithPath: NSString(string: "~/gjc-agent").expandingTildeInPath)
                .appendingPathComponent("sessions").path,
        ])
        XCTAssertEqual(LocalUsageReader.computeGjcSessionRoots(agentDirValue: "  ", home: home).count, 1,
                       "a blank override is ignored")
        let collapsed = LocalUsageReader.computeGjcSessionRoots(
            agentDirValue: home.appendingPathComponent(".gjc/agent").path, home: home)
        XCTAssertEqual(collapsed.count, 1, "an override equal to the default collapses")
        XCTAssertFalse(roots.contains { $0.path.contains("/.pi/") }, "PI_CODING_AGENT_DIR stays with the Pi provider")
    }

    func testSettingsCuratedRootsMatchTheReaderDefaults() {
        XCTAssertEqual(CustomScanRoots.curatedRoots(for: "gjc").map(\.path),
                       LocalUsageReader.computeGjcSessionRoots().map(\.path))
        XCTAssertTrue(CustomScanRoots.curatedRoots(for: "gjc").contains { $0.path.hasSuffix("/.gjc/agent/sessions") })
    }

    /// `customScanRoots.gjc` adds existing folders to the default root; it never replaces it.
    func testCustomRootAddsToTheDefaults() throws {
        let home = root.deletingLastPathComponent().appendingPathComponent("home")
        let extra = root.deletingLastPathComponent().appendingPathComponent("extra/sessions")
        try FileManager.default.createDirectory(at: extra, withIntermediateDirectories: true)
        let defaults = LocalUsageReader.computeGjcSessionRoots(agentDirValue: nil, home: home)
        let union = CustomScanRoots.union(defaults: defaults, extraRaw: extra.path).map(\.path)
        XCTAssertEqual(union.count, 2, "a custom root is added, the default root is kept")
        XCTAssertTrue(union.contains { $0.hasSuffix("/home/.gjc/agent/sessions") })
        XCTAssertTrue(union.contains { $0.hasSuffix("/extra/sessions") })
    }

    // MARK: Provider and store

    func testProviderFetchDailyForwardsModelsAndKeepsEstimate() async throws {
        let now = Date()
        let iso = Self.isoUTC.string(from: now)
        let ms = Int64(now.timeIntervalSince1970 * 1000)
        let jsonl = """
        {"type":"message","id":"m0000001","timestamp":"\(iso)","message":{"role":"assistant","model":"claude-opus-5-5","usage":{"input":100,"output":20,"cacheRead":0,"cacheWrite":0,"totalTokens":120,"cost":{"total":0.01}},"stopReason":"stop","timestamp":\(ms)}}
        {"type":"message","id":"m0000002","timestamp":"\(iso)","message":{"role":"assistant","model":"gpt-5.5","usage":{"input":10,"output":5,"cacheRead":0,"cacheWrite":0,"totalTokens":15,"cost":{"total":0.002}},"stopReason":"stop","timestamp":\(ms + 1)}}
        """
        _ = try writeSession(jsonl, name: "today")
        let provider = LocalGjcProvider(cache: LocalUsageCache(gjcRoots: [root], fileURL: cacheFile))
        let fetched = try await provider.fetchDaily()
        let daily = try XCTUnwrap(fetched)
        XCTAssertEqual(daily.totalTokens, 135)
        XCTAssertEqual(daily.totalCost, 0.012, accuracy: 1e-9)
        XCTAssertEqual(daily.costCoverage, .estimate)
        let models = try XCTUnwrap(daily.models)
        XCTAssertEqual(models["claude-opus-5-5"], 120)
        XCTAssertEqual(models["gpt-5.5"], 15)
        let enrichment = await provider.fetchEnrichment()
        XCTAssertTrue(enrichment.blocksOK && enrichment.periodsOK)
        XCTAssertEqual(enrichment.monthTotal?.totalTokens, 135)
    }

    func testMissingRootIsNoUsageNotAFailure() async throws {
        let missing = root.appendingPathComponent("does-not-exist")
        let provider = LocalGjcProvider(cache: LocalUsageCache(gjcRoots: [missing], fileURL: cacheFile))
        let daily = try await provider.fetchDaily()
        XCTAssertNil(daily, "no session files is no usage, not a read failure")
        let enrichment = await provider.fetchEnrichment()
        XCTAssertTrue(enrichment.blocksOK && enrichment.periodsOK, "an empty scan is a successful empty enrichment")
        XCTAssertEqual(enrichment.monthTotal?.totalTokens ?? 0, 0)
    }

    /// Through the consuming store: GJC usage shows up in the provider-agnostic totals, and an
    /// absent GJC tree yields no snapshot and no error.
    @MainActor
    func testStoreRefreshAggregatesGjcAndEmptyTreeStaysHiddenWithoutError() async throws {
        let now = Date()
        let iso = Self.isoUTC.string(from: now)
        let ms = Int64(now.timeIntervalSince1970 * 1000)
        _ = try writeSession(#"{"type":"message","id":"s0000001","timestamp":"\#(iso)","message":{"role":"assistant","model":"claude-opus-5-5","usage":{"input":1000,"output":200,"cacheRead":700,"cacheWrite":100,"totalTokens":2000,"cost":{"total":0.5}},"stopReason":"stop","timestamp":\#(ms)}}"#,
                             name: "store")
        let suite = "GjcUsageTests.store.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let base = cacheFile.deletingLastPathComponent()

        func store(_ roots: [URL]) -> UsageStore {
            UsageStore(
                providers: [LocalGjcProvider(cache: LocalUsageCache(
                    gjcRoots: roots, fileURL: base.appendingPathComponent("\(UUID().uuidString).json")))],
                claudeLimitsProvider: NoLimitsForGjc(),
                codexLimitsProvider: NoCodexLimitsForGjc(),
                statusProvider: NoStatusForGjc(),
                autoRefresh: false,
                defaults: defaults)
        }

        let withData = store([root])
        await withData.refresh(scheduleEmptyRetry: false)
        XCTAssertEqual(withData.snapshots.map(\.providerID), ["gjc"])
        XCTAssertEqual(withData.todayTotalTokens, 2000)
        XCTAssertEqual(withData.todayTokensByProvider["gjc"], 2000)
        XCTAssertEqual(withData.monthTotalTokens, 2000)
        XCTAssertNil(withData.lastErrorDescription)

        let empty = store([root.appendingPathComponent("missing")])
        await empty.refresh(scheduleEmptyRetry: false)
        XCTAssertTrue(empty.snapshots.isEmpty)
        XCTAssertNil(empty.lastErrorDescription)
        XCTAssertNotNil(empty.lastUpdated, "no data is a successful refresh, not a failure")
    }

    @MainActor
    func testProviderIsRegisteredWithExpectedIdentity() throws {
        let provider = LocalGjcProvider()
        XCTAssertEqual(provider.id, "gjc")
        XCTAssertEqual(provider.displayName, "GJC")
        XCTAssertTrue(provider.reportsCost)
        let suite = "GjcRegistration-\(UUID())"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let ids = UsageStore(autoRefresh: false, defaults: defaults).registeredProviderIDs
        // Appended after the existing providers, so their daily-trend palette slots do not shift.
        XCTAssertEqual(ids.last, "gjc")
    }

    // MARK: Local smoke (opt-in, read-only)

    /// `PTB_PARITY=1 swift test --filter GjcUsageTests/testPrintRealGjcAggregate` prints today's
    /// GJC total through the production cache path (injected temp cache file, real roots).
    func testPrintRealGjcAggregate() async throws {
        guard ProcessInfo.processInfo.environment["PTB_PARITY"] == "1" else {
            throw XCTSkip("set PTB_PARITY=1 for the local GJC smoke test")
        }
        let roots = LocalUsageReader.gjcSessionRoots
        guard roots.contains(where: { FileManager.default.fileExists(atPath: $0.path) }) else {
            throw XCTSkip("no GJC sessions on this machine")
        }
        let provider = LocalGjcProvider(cache: LocalUsageCache(gjcRoots: roots, fileURL: cacheFile))
        let daily = try await provider.fetchDaily()
        let today = LocalUsageReader.todayKey()
        let entries = LocalUsageReader.gjcEntries(
            modifiedSince: Calendar.current.startOfDay(for: Date()), roots: roots)
            .filter { $0.localDay == today }
        print("GJC_NATIVE_PARITY day=\(today) providerToday=\(daily?.totalTokens ?? 0) readerToday=\(entries.reduce(0) { $0 + $1.total }) events=\(entries.count)")
    }

    private static let isoUTC: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
        return formatter
    }()
}
