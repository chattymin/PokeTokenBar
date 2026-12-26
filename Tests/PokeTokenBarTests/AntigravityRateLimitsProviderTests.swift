import Security
import XCTest
@testable import PokeTokenBar

final class AntigravityRateLimitsProviderTests: XCTestCase {

    private let sampleJSON = """
    {
      "groups": [
        {
          "displayName": "Gemini Models",
          "description": "Models within this group: Gemini Flash, Gemini Pro",
          "buckets": [
            {
              "bucketId": "gemini-weekly",
              "displayName": "Weekly Limit Remaining",
              "window": "weekly",
              "resetTime": "2026-08-25T08:01:13Z",
              "description": "You have used some of your weekly limit, it will fully refresh in 4 days, 7 hours.",
              "remainingFraction": 0.94
            },
            {
              "bucketId": "gemini-5h",
              "displayName": "Five Hour Limit Remaining",
              "window": "5h",
              "resetTime": "2026-08-21T04:46:04Z",
              "description": "You have used some of your 5-hour limit, it will fully refresh in 3 hours, 53 minutes.",
              "remainingFraction": 0.85
            }
          ]
        },
        {
          "displayName": "Claude and GPT models",
          "description": "Models within this group: Claude Opus, Claude Sonnet, GPT-OSS",
          "buckets": [
            {
              "bucketId": "3p-weekly",
              "displayName": "Weekly Limit Remaining",
              "window": "weekly",
              "resetTime": "2026-08-28T00:52:38Z",
              "remainingFraction": 1.0
            },
            {
              "bucketId": "3p-5h",
              "displayName": "Five Hour Limit Remaining",
              "window": "5h",
              "resetTime": "2026-08-21T05:52:38Z",
              "remainingFraction": 0.50
            }
          ]
        }
      ],
      "description": "Quota summary description"
    }
    """

    func testDecodingQuotaSummary() throws {
        let data = Data(sampleJSON.utf8)
        let status = try JSONDecoder().decode(AntigravityRateLimitStatus.self, from: data)

        XCTAssertTrue(status.hasVisibleLimit)
        XCTAssertEqual(status.groups.count, 2)

        let gemini = try XCTUnwrap(status.geminiGroup)
        XCTAssertEqual(gemini.displayName, "Gemini Models")
        XCTAssertEqual(gemini.buckets.count, 2)

        let gemini5h = try XCTUnwrap(gemini.fiveHourBucket)
        XCTAssertEqual(gemini5h.bucketId, "gemini-5h")
        XCTAssertEqual(gemini5h.remainingFraction, 0.85)
        XCTAssertEqual(gemini5h.usedPercent, 15.0, accuracy: 0.001)
        XCTAssertNotNil(gemini5h.resetDate)

        let geminiWeekly = try XCTUnwrap(gemini.weeklyBucket)
        XCTAssertEqual(geminiWeekly.usedPercent, 6.0, accuracy: 0.001)

        let tp = try XCTUnwrap(status.thirdPartyGroup)
        XCTAssertEqual(tp.displayName, "Claude and GPT models")
        let tp5h = try XCTUnwrap(tp.fiveHourBucket)
        XCTAssertEqual(tp5h.usedPercent, 50.0, accuracy: 0.001)

        // maxPrimaryUsedPercent should be max(15.0, 50.0) = 50.0
        XCTAssertEqual(status.maxPrimaryUsedPercent, 50.0)
    }

    /// `remaining` is a protobuf oneof upstream, and the field is sometimes omitted. One such
    /// bucket used to fail the whole decode, so every Antigravity bar froze at its last value.
    /// The bucket is unknown — not exhausted — so it is dropped and the rest still decodes.
    func testBucketWithoutRemainingFractionDoesNotDropTheResponse() throws {
        let json = """
        {"groups": [
          {"displayName": "Gemini Models", "buckets": [
            {"bucketId": "gemini-weekly", "displayName": "Weekly", "window": "weekly", "remainingFraction": 0.4},
            {"bucketId": "gemini-5h", "displayName": "Five Hour", "window": "5h",
             "resetTime": "2026-08-21T04:46:04Z", "description": "not used yet"}
          ]},
          {"displayName": "Claude and GPT models", "buckets": [
            {"bucketId": "3p-5h", "displayName": "Five Hour", "window": "5h"}
          ]}
        ]}
        """
        let status = try JSONDecoder().decode(AntigravityRateLimitStatus.self, from: Data(json.utf8))
        let gemini = try XCTUnwrap(status.geminiGroup)
        XCTAssertEqual(gemini.buckets.map(\.bucketId), ["gemini-weekly"])
        XCTAssertEqual(gemini.weeklyBucket?.usedPercent ?? -1, 60, accuracy: 0.001)
        XCTAssertNil(gemini.fiveHourBucket, "an unknown bucket is not shown as 100% used")
        XCTAssertEqual(status.thirdPartyGroup?.buckets.count, 0)
        XCTAssertTrue(status.hasVisibleLimit)
        XCTAssertNil(status.maxPrimaryUsedPercent)
    }

    func testMalformedBucketIsSkippedButMalformedEnvelopeStillFails() throws {
        let json = """
        {"groups": [{"displayName": "Gemini", "buckets": [
          {"displayName": "no id", "remainingFraction": 0.5},
          {"bucketId": "g-5h", "displayName": "Five Hour", "window": "5h", "remainingFraction": 0.25}
        ]}]}
        """
        let status = try JSONDecoder().decode(AntigravityRateLimitStatus.self, from: Data(json.utf8))
        XCTAssertEqual(status.groups.first?.buckets.map(\.bucketId), ["g-5h"])
        XCTAssertThrowsError(try JSONDecoder().decode(AntigravityRateLimitStatus.self,
                                                      from: Data(#"{"groups": [{"buckets": []}]}"#.utf8)))
    }

    @MainActor
    func testUsageStoreIntegration() async throws {
        let data = Data(sampleJSON.utf8)
        let status = try JSONDecoder().decode(AntigravityRateLimitStatus.self, from: data)

        let suite = "test.antigravity.limits.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }

        defaults.set(true, forKey: "showLimitInMenu")

        let fakeProvider = FakeAntigravityUsageProvider(id: "antigravity", displayName: "Antigravity", todayTokens: 50_000)
        let fakeLimits = FakeAntigravityLimits(status: status)

        let store = UsageStore(
            providers: [fakeProvider],
            antigravityLimitsProvider: fakeLimits,
            autoRefresh: false,
            defaults: defaults
        )

        await store.refresh()

        XCTAssertNotNil(store.antigravityLimits)
        XCTAssertEqual(store.antigravityLimits?.maxPrimaryUsedPercent, 50.0)

        // Menu lines should include AGY 50%
        let lines = store.menuLines
        XCTAssertTrue(lines.contains(where: { $0.contains("AGY 50%") }))

        // Candy windows
        let byWindow = Dictionary(uniqueKeysWithValues: store.candyEligibleWindows.map { ($0.key, $0) })
        let gemini5h = byWindow["antigravity.gemini.5h"]
        XCTAssertNotNil(gemini5h)
        XCTAssertEqual(try XCTUnwrap(gemini5h?.utilization), 15.0, accuracy: 0.01)

        let tp5h = byWindow["antigravity.3p.5h"]
        XCTAssertNotNil(tp5h)
        XCTAssertEqual(try XCTUnwrap(tp5h?.utilization), 50.0, accuracy: 0.01)

        let geminiWeekly = byWindow["antigravity.gemini.weekly"]
        XCTAssertNotNil(geminiWeekly)
        XCTAssertEqual(try XCTUnwrap(geminiWeekly?.utilization), 6.0, accuracy: 0.01)
    }

    @MainActor
    func testAntigravityLimitsStalenessThreshold() async throws {
        let data = Data(sampleJSON.utf8)
        let status = try JSONDecoder().decode(AntigravityRateLimitStatus.self, from: data)

        let fakeProvider = FakeAntigravityUsageProvider(id: "antigravity", displayName: "Antigravity", todayTokens: 10_000)
        let fakeLimits = FakeAntigravityLimits(status: status)

        let store = UsageStore(
            providers: [fakeProvider],
            antigravityLimitsProvider: fakeLimits,
            autoRefresh: false
        )

        XCTAssertFalse(store.antigravityLimitsStale)

        await store.refresh()
        XCTAssertFalse(store.antigravityLimitsStale)
    }

    @MainActor
    func testAntigravityManualRefreshUpdatesState() async throws {
        let data = Data(sampleJSON.utf8)
        let status = try JSONDecoder().decode(AntigravityRateLimitStatus.self, from: data)

        let fakeLimits = FakeAntigravityLimits(status: status)
        let store = UsageStore(
            providers: [],
            antigravityLimitsProvider: fakeLimits,
            autoRefresh: false
        )

        XCTAssertNil(store.antigravityLimits)
        await store.refreshAntigravityLimitsFromKeychain()
        XCTAssertNotNil(store.antigravityLimits)
        XCTAssertFalse(store.isRefreshingAntigravityLimits)
    }

    func testDefaultTokenFileURLsIncludeCLIAndIDEPaths() {
        let urls = AntigravityTokenCache.defaultTokenFileURLs.map(\.path)
        XCTAssertTrue(urls.contains { $0.hasSuffix(".gemini/antigravity-cli/antigravity-oauth-token") })
        XCTAssertTrue(urls.contains { $0.hasSuffix(".gemini/antigravity-ide/antigravity-oauth-token") })
        XCTAssertTrue(urls.contains { $0.hasSuffix(".gemini/antigravity/antigravity-oauth-token") })
        XCTAssertTrue(urls.contains { $0.hasSuffix("antigravity-token.json") })
    }

    func testHasTokenFileReflectsDiskPresence() throws {
        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ptb-test-has-token-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let file = tempDir.appendingPathComponent("antigravity-oauth-token")
        let cache = AntigravityTokenCache(tokenFileURLs: [file])
        let provider = AntigravityRateLimitsProvider(tokenCache: cache, environmentValue: { _ in nil })

        XCTAssertFalse(cache.hasTokenFile)
        XCTAssertFalse(provider.hasTokenFile)

        let tokenJSON = """
        {
            "auth_method": "oauth",
            "token": {
                "access_token": "ya29.test",
                "token_type": "Bearer"
            }
        }
        """
        try Data(tokenJSON.utf8).write(to: file, options: .atomic)

        XCTAssertTrue(cache.hasTokenFile)
        XCTAssertTrue(provider.hasTokenFile)
    }

    private static func fetchWithAICode(
        statusCode: Int?, body: String, expectedURLs: [URL],
        environment: [String: String] = [:], onAICodeRequest: (() throws -> Void)? = nil
    ) async throws -> AntigravityRateLimitStatus {
        AppEnv.allowLiveFetchForTesting = true
        MockOAuthURLProtocol.reset()
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer {
            AppEnv.allowLiveFetchForTesting = false
            MockOAuthURLProtocol.reset()
            try? FileManager.default.removeItem(at: file)
        }
        try Data(#"{"token":{"access_token":"test-token"}}"#.utf8).write(to: file)
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOAuthURLProtocol.self]
        let session = URLSession(configuration: config)
        let cache = AntigravityTokenCache(tokenFileURLs: [file], urlSession: session)
        let provider = AntigravityRateLimitsProvider(
            tokenCache: cache, urlSession: session, environmentValue: { environment[$0] })

        var urls: [URL] = []
        MockOAuthURLProtocol.requestHandler = { request in
            let url = try XCTUnwrap(request.url)
            urls.append(url)
            if url == AntigravityRateLimitsProvider.aiCodeURL {
                XCTAssertEqual(url.absoluteString, "https://aicode.googleapis.com/v1alpha/remote:getUserQuotaSummary")
                XCTAssertEqual(request.httpMethod, "GET")
                XCTAssertNil(MockOAuthURLProtocol.extractBodyData(from: request))
                XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
                XCTAssertEqual(request.value(forHTTPHeaderField: "User-Agent"), "antigravity/2.9.1")
                try onAICodeRequest?()
                guard let statusCode else { throw URLError(.timedOut) }
                let response = try XCTUnwrap(HTTPURLResponse(
                    url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil))
                return (response, Data(body.utf8))
            }
            let cloudCode = """
            {"groups":[{"displayName":"Claude and GPT models","buckets":[
              {"bucketId":"3p-5h","displayName":"Five Hour Limit Remaining","window":"5h","remainingFraction":1}
            ]}]}
            """
            return (HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!, Data(cloudCode.utf8))
        }
        defer { XCTAssertEqual(urls, expectedURLs) }
        return try await provider.fetch()
    }

    func testCloudCodeOverrideSkipsAICode() async throws {
        let environment = UsageEnvironment.resolve(
            names: ["CLOUD_CODE_URL"], processEnvironment: ["CLOUD_CODE_URL": "https://proxy.example"],
            shellLookup: { _ in [:] })
        let quotaURL = try XCTUnwrap(URL(string: "https://proxy.example/v1internal:retrieveUserQuotaSummary"))
        _ = try await Self.fetchWithAICode(
            statusCode: 403, body: "", expectedURLs: [quotaURL], environment: environment)
    }

    func testCancellationDuringAICodeGETSkipsCloudCode() async throws {
        let received = expectation(description: "AICode GET 수신")
        let cancelled = DispatchSemaphore(value: 0)
        let task = Task { @Sendable in
            try await AntigravityRateLimitsProviderTests.fetchWithAICode(
                statusCode: nil, body: "", expectedURLs: [AntigravityRateLimitsProvider.aiCodeURL]
            ) {
                received.fulfill()
                XCTAssertEqual(cancelled.wait(timeout: .now() + 5), .success)
                throw URLError(.cancelled)
            }
        }
        await fulfillment(of: [received], timeout: 5)
        task.cancel()
        cancelled.signal()
        do {
            _ = try await task.value
            XCTFail("요청 도중 취소한 작업이 한도 조회를 계속했습니다.")
        } catch is CancellationError {
            return
        }
    }

    func testCancelledFetchSkipsQuotaRequests() async throws {
        let task = Task { @Sendable in
            withUnsafeCurrentTask { $0?.cancel() }
            return try await AntigravityRateLimitsProviderTests.fetchWithAICode(
                statusCode: 403, body: "", expectedURLs: [])
        }
        do {
            _ = try await task.value
            XCTFail("취소된 요청이 한도 조회를 계속했습니다.")
        } catch is CancellationError {
            return
        }
    }

    func testAICodeReturnsBothGroupsWithoutCloudCode() async throws {
        let body = """
        {"summary":{"response":{"groups":[
          {"displayName":"Gemini Models","buckets":[
            {"bucketId":"gemini-weekly","displayName":"Weekly Limit Remaining","window":"weekly","remainingFraction":0.0303287},
            {"bucketId":"gemini-5h","displayName":"Five Hour Limit Remaining","window":"5h","remainingFraction":0}
          ]},
          {"displayName":"Claude and GPT models","buckets":[
            {"bucketId":"3p-weekly","displayName":"Weekly Limit Remaining","window":"weekly","remainingFraction":1},
            {"bucketId":"3p-5h","displayName":"Five Hour Limit Remaining","window":"5h","remainingFraction":1}
          ]}
        ]}}}
        """
        let status = try await Self.fetchWithAICode(statusCode: 200, body: body, expectedURLs: [AntigravityRateLimitsProvider.aiCodeURL])
        XCTAssertEqual(status.groups.count, 2)
        XCTAssertNotNil(status.thirdPartyGroup)
        let gemini = try XCTUnwrap(status.geminiGroup)
        XCTAssertEqual(gemini.fiveHourBucket?.usedPercent, 100)
        XCTAssertEqual(try XCTUnwrap(gemini.weeklyBucket).usedPercent, 97, accuracy: 0.1)
    }

    func testAICodeFailuresFallBackToCloudCode() async throws {
        for code in [401, 403, 404, 429, 503, nil] {
            let status = try await Self.fetchWithAICode(
                statusCode: code, body: #"{"summary":{"response":\#(sampleJSON)}}"#,
                expectedURLs: [AntigravityRateLimitsProvider.aiCodeURL, AntigravityRateLimitsProvider.dailyURL])
            XCTAssertNil(status.geminiGroup)
            XCTAssertNotNil(status.thirdPartyGroup)
        }
    }

    func testInvalidOrEmptyAICodeSummaryFallsBackToCloudCode() async throws {
        for body in [sampleJSON, #"{"summary":{"response":{"groups":[]}}}"#] {
            let status = try await Self.fetchWithAICode(statusCode: 200, body: body,
                expectedURLs: [AntigravityRateLimitsProvider.aiCodeURL, AntigravityRateLimitsProvider.dailyURL])
            XCTAssertNil(status.geminiGroup)
            XCTAssertNotNil(status.thirdPartyGroup)
        }
    }

    func testQuota403ResolvesProjectViaLoadCodeAssistAndRetries() async throws {
        AppEnv.allowLiveFetchForTesting = true
        defer { AppEnv.allowLiveFetchForTesting = false }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ptb-test-403-project-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let file = tempDir.appendingPathComponent("antigravity-oauth-token")
        let tokenJSON = """
        {"token": {"access_token": "ya29.test-token"}}
        """
        try Data(tokenJSON.utf8).write(to: file, options: .atomic)

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOAuthURLProtocol.self]
        let session = URLSession(configuration: config)

        var recordedPaths: [String] = []
        MockOAuthURLProtocol.reset()
        defer { MockOAuthURLProtocol.reset() }
        MockOAuthURLProtocol.requestHandler = { request in
            let url = try XCTUnwrap(request.url)
            if url == AntigravityRateLimitsProvider.aiCodeURL {
                return (HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!, Data())
            }
            recordedPaths.append(url.path)
            let bodyData = MockOAuthURLProtocol.extractBodyData(from: request) ?? Data()
            let bodyJSON = (try? JSONSerialization.jsonObject(with: bodyData) as? [String: Any]) ?? [:]

            if url.path.hasSuffix(":loadCodeAssist") {
                let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, Data(#"{"cloudaicompanionProject":"aicode-consumers"}"#.utf8))
            }

            if (bodyJSON["project"] as? String) == "aicode-consumers" {
                let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
                return (resp, Data(self.sampleJSON.utf8))
            }

            let resp = HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!
            return (resp, Data(#"{"error":{"code":403,"status":"PERMISSION_DENIED"}}"#.utf8))
        }

        let cache = AntigravityTokenCache(tokenFileURLs: [file], urlSession: session)
        let provider = AntigravityRateLimitsProvider(
            tokenCache: cache, urlSession: session, environmentValue: { _ in nil })
        let status = try await provider.fetch(allowKeychainPrompt: false)

        XCTAssertEqual(status.maxPrimaryUsedPercent, 50.0)
        XCTAssertEqual(recordedPaths, [
            "/v1internal:retrieveUserQuotaSummary",
            "/v1internal:loadCodeAssist",
            "/v1internal:retrieveUserQuotaSummary",
        ])
    }

    func testQuota403FallsBackToPrimaryURLWhenDailyFails() async throws {
        AppEnv.allowLiveFetchForTesting = true
        defer { AppEnv.allowLiveFetchForTesting = false }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ptb-test-403-fallback-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let file = tempDir.appendingPathComponent("antigravity-oauth-token")
        let tokenJSON = """
        {"token": {"access_token": "ya29.test-token"}}
        """
        try Data(tokenJSON.utf8).write(to: file, options: .atomic)

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOAuthURLProtocol.self]
        let session = URLSession(configuration: config)

        var recordedHosts: [String] = []
        MockOAuthURLProtocol.reset()
        defer { MockOAuthURLProtocol.reset() }
        MockOAuthURLProtocol.requestHandler = { request in
            let url = try XCTUnwrap(request.url)
            if url == AntigravityRateLimitsProvider.aiCodeURL {
                return (HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!, Data())
            }
            if url.path.hasSuffix(":retrieveUserQuotaSummary") {
                recordedHosts.append(url.host ?? "")
            }
            if url.host == "daily-cloudcode-pa.googleapis.com" {
                let code = url.path.hasSuffix(":loadCodeAssist") ? 500 : 403
                let resp = HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: nil)!
                return (resp, Data("{}".utf8))
            }
            let resp = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (resp, Data(self.sampleJSON.utf8))
        }

        let cache = AntigravityTokenCache(tokenFileURLs: [file], urlSession: session)
        let provider = AntigravityRateLimitsProvider(
            tokenCache: cache, urlSession: session, environmentValue: { _ in nil })
        let status = try await provider.fetch(allowKeychainPrompt: false)

        XCTAssertEqual(status.maxPrimaryUsedPercent, 50.0)
        XCTAssertEqual(recordedHosts, [
            "daily-cloudcode-pa.googleapis.com",
            "cloudcode-pa.googleapis.com",
        ])
    }

    func testProjectLookupRateLimitStopsQuotaRetryAndFallback() async throws {
        AppEnv.allowLiveFetchForTesting = true
        defer { AppEnv.allowLiveFetchForTesting = false }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ptb-test-project-rate-limit-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let file = tempDir.appendingPathComponent("antigravity-oauth-token")
        try Data(#"{"token":{"access_token":"test-token"}}"#.utf8).write(to: file)

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOAuthURLProtocol.self]
        let session = URLSession(configuration: config)
        MockOAuthURLProtocol.reset()
        defer { MockOAuthURLProtocol.reset() }
        MockOAuthURLProtocol.requestHandler = { request in
            let url = try XCTUnwrap(request.url)
            if url == AntigravityRateLimitsProvider.aiCodeURL {
                return (HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!, Data())
            }
            let status = url.path.hasSuffix(":loadCodeAssist") ? 429 : 403
            let response = try XCTUnwrap(HTTPURLResponse(
                url: url, statusCode: status, httpVersion: nil, headerFields: ["Retry-After": "60"]))
            return (response, Data("{}".utf8))
        }

        let cache = AntigravityTokenCache(tokenFileURLs: [file], urlSession: session)
        let provider = AntigravityRateLimitsProvider(
            tokenCache: cache, urlSession: session, environmentValue: { _ in nil })
        do {
            _ = try await provider.fetch(allowKeychainPrompt: false)
            XCTFail("Expected the project lookup to be rate limited")
        } catch {
            XCTAssertEqual(error as? LimitsError, .rateLimited(retryAfter: 60))
        }
        XCTAssertEqual(MockOAuthURLProtocol.requestCount, 3)
    }

    func testQuota403RefreshesTokenWhenFallbackIsUnavailable() async throws {
        AppEnv.allowLiveFetchForTesting = true
        defer { AppEnv.allowLiveFetchForTesting = false }

        let tempDir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ptb-test-403-token-refresh-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tempDir) }

        let file = tempDir.appendingPathComponent("antigravity-oauth-token")
        try Data(#"{"token":{"access_token":"old-fixture","refresh_token":"refresh-fixture"}}"#.utf8).write(to: file)

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOAuthURLProtocol.self]
        let session = URLSession(configuration: config)
        let projectURL = try XCTUnwrap(URL(string: "https://daily-cloudcode-pa.googleapis.com/v1internal:loadCodeAssist"))
        var requests: [URL] = []
        MockOAuthURLProtocol.reset()
        defer { MockOAuthURLProtocol.reset() }
        MockOAuthURLProtocol.requestHandler = { request in
            let url = try XCTUnwrap(request.url)
            requests.append(url)
            let status: Int
            let body: String
            switch url {
            case AntigravityRateLimitsProvider.googleTokenURL:
                status = 200
                body = #"{"access_token":"new-fixture","expires_in":3600}"#
            case AntigravityRateLimitsProvider.dailyURL:
                let refreshed = request.value(forHTTPHeaderField: "Authorization") == "Bearer new-fixture"
                status = refreshed ? 200 : 403
                body = refreshed ? self.sampleJSON : "{}"
            case AntigravityRateLimitsProvider.aiCodeURL, projectURL:
                status = 403
                body = "{}"
            default:
                status = 503
                body = "{}"
            }
            let response = try XCTUnwrap(HTTPURLResponse(
                url: url, statusCode: status, httpVersion: nil, headerFields: nil))
            return (response, Data(body.utf8))
        }

        let cache = AntigravityTokenCache(tokenFileURLs: [file], urlSession: session)
        let provider = AntigravityRateLimitsProvider(
            tokenCache: cache, urlSession: session, environmentValue: { _ in nil })
        let status = try await provider.fetch(allowKeychainPrompt: false)

        XCTAssertEqual(status.maxPrimaryUsedPercent, 50.0)
        XCTAssertEqual(requests, [
            AntigravityRateLimitsProvider.aiCodeURL,
            AntigravityRateLimitsProvider.dailyURL,
            projectURL,
            AntigravityRateLimitsProvider.primaryURL,
            AntigravityRateLimitsProvider.googleTokenURL,
            AntigravityRateLimitsProvider.aiCodeURL,
            AntigravityRateLimitsProvider.dailyURL,
        ])
    }

    func testKeychainOnlyAutoPollRecoversAfterProjectLookupOutage() async throws {
        AppEnv.allowLiveFetchForTesting = true
        let savedGate = KeychainAccessGate.isDisabled
        KeychainAccessGate.isDisabled = false
        KeychainReader.copyMatchingForTesting = { _, result in
            let json = #"{"token":{"access_token":"keychain-fixture","refresh_token":"refresh-fixture"}}"#
            result = Data(json.utf8) as CFData
            return errSecSuccess
        }
        MockOAuthURLProtocol.reset()
        defer {
            AppEnv.allowLiveFetchForTesting = false
            KeychainAccessGate.isDisabled = savedGate
            KeychainReader.copyMatchingForTesting = nil
            KeychainReader.resetQueryCountForTesting()
            MockOAuthURLProtocol.reset()
        }

        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [MockOAuthURLProtocol.self]
        let session = URLSession(configuration: config)
        let cache = AntigravityTokenCache(tokenFileURLs: [], urlSession: session)
        let provider = AntigravityRateLimitsProvider(
            tokenCache: cache, urlSession: session, environmentValue: { _ in nil })

        var projectAvailable = true
        MockOAuthURLProtocol.requestHandler = { request in
            let url = try XCTUnwrap(request.url)
            if url == AntigravityRateLimitsProvider.aiCodeURL {
                return (HTTPURLResponse(url: url, statusCode: 403, httpVersion: nil, headerFields: nil)!, Data())
            }
            let status: Int
            let body: String
            if url == AntigravityRateLimitsProvider.googleTokenURL {
                status = 200
                body = #"{"access_token":"valid-fixture","expires_in":3600}"#
            } else if url == AntigravityRateLimitsProvider.primaryURL {
                status = 503
                body = "{}"
            } else if url.path.hasSuffix(":loadCodeAssist") {
                status = projectAvailable ? 200 : 503
                body = projectAvailable ? #"{"cloudaicompanionProject":"fixture-project"}"# : "{}"
            } else {
                let requestData = try XCTUnwrap(MockOAuthURLProtocol.extractBodyData(from: request))
                let payload = try JSONDecoder().decode([String: String].self, from: requestData)
                let hasProject = payload["project"] == "fixture-project"
                status = hasProject ? 200 : 403
                body = hasProject ? self.sampleJSON : "{}"
            }
            let response = try XCTUnwrap(HTTPURLResponse(
                url: url, statusCode: status, httpVersion: nil, headerFields: nil))
            return (response, Data(body.utf8))
        }

        let manual = try await provider.fetch(allowKeychainPrompt: true)
        XCTAssertEqual(manual.maxPrimaryUsedPercent, 50)
        KeychainReader.resetQueryCountForTesting()

        projectAvailable = false
        do {
            _ = try await provider.fetch(allowKeychainPrompt: false)
            XCTFail("Expected quota lookup to fail during the outage")
        } catch {
            XCTAssertEqual(error as? LimitsError, .httpStatus(503))
        }

        projectAvailable = true
        let recovered = try await provider.fetch(allowKeychainPrompt: false)
        XCTAssertEqual(recovered.maxPrimaryUsedPercent, 50)
        XCTAssertEqual(KeychainReader.queryCount, 0)
    }
}

private struct FakeAntigravityLimits: AntigravityLimitsProviding {
    var status: AntigravityRateLimitStatus?
    func fetch(allowKeychainPrompt: Bool) async throws -> AntigravityRateLimitStatus {
        guard let status else { throw LimitsError.keychainInteractionNotAllowed }
        return status
    }
}

private final class FakeAntigravityUsageProvider: UsageProvider, @unchecked Sendable {
    let id: String
    let displayName: String
    let reportsCost: Bool = false
    let todayTokens: Int

    init(id: String, displayName: String, todayTokens: Int) {
        self.id = id
        self.displayName = displayName
        self.todayTokens = todayTokens
    }

    func fetchDaily() async throws -> DailyUsage? {
        DailyUsage(
            date: LocalUsageReader.todayKey(),
            inputTokens: todayTokens / 2,
            outputTokens: todayTokens / 2,
            cacheCreationTokens: 0,
            cacheReadTokens: 0,
            totalTokens: todayTokens,
            totalCost: 0
        )
    }

    func fetchEnrichment() async -> ProviderEnrichment {
        ProviderEnrichment()
    }
}
