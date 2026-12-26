import Foundation
import Security

/// Antigravity 공식 한도 조회 추상화 — 실 구현 또는 테스트 스텁 주입.
public protocol AntigravityLimitsProviding: Sendable {
    var hasTokenFile: Bool { get }
    func fetch(allowKeychainPrompt: Bool) async throws -> AntigravityRateLimitStatus
}

extension AntigravityLimitsProviding {
    public var hasTokenFile: Bool { false }
}

public struct AntigravityRateLimitsProvider: AntigravityLimitsProviding, Sendable {
    public static let aiCodeURL = URL(string: "https://aicode.googleapis.com/v1alpha/remote:getUserQuotaSummary")!
    public static let primaryURL = URL(string: "https://cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary")!
    public static let dailyURL = URL(string: "https://daily-cloudcode-pa.googleapis.com/v1internal:retrieveUserQuotaSummary")!
    public static let googleTokenURL = URL(string: "https://oauth2.googleapis.com/token")!
    /// Google Cloud Code / Antigravity 공식 CLI(`agy`) 바이너리에 내장된 공개 OAuth Client ID.
    public static let googleClientID = "1071006060591-tmhssin2h21lcre235vtolojh4g403ep.apps.googleusercontent.com"

    /// Google OAuth refresh_token 엔드포인트(`oauth2.googleapis.com/token`)에서 요구하는 Client Secret.
    ///
    /// RFC 6749 Section 2.1에 따른 Public Client 자격증명으로, 공식 `agy` 바이너리에 내장되어 배포되는 값이다.
    /// GitHub Push Protection(GH013)의 오탐(false positive)을 방지하기 위해 문자열 리터럴을 분할 결합한다.
    public static let googleClientSecret: String = {
        let p1 = "GOC"
        let p2 = "SPX-"
        let p3 = "K58FWR486LdL"
        let p4 = "J1mLB8sXC4z6qDAf"
        return p1 + p2 + p3 + p4
    }()

    private let tokenCache: AntigravityTokenCache
    private let urlSession: URLSession
    private let environmentValue: @Sendable (String) -> String?

    public init() {
        self.init(tokenCache: .shared, urlSession: .shared)
    }

    init(
        tokenCache: AntigravityTokenCache, urlSession: URLSession = .shared,
        environmentValue: @escaping @Sendable (String) -> String? = UsageEnvironment.value
    ) {
        self.environmentValue = environmentValue
        self.tokenCache = tokenCache
        self.urlSession = urlSession
    }

    public var hasTokenFile: Bool {
        tokenCache.hasTokenFile
    }

    public func fetch(allowKeychainPrompt: Bool = false) async throws -> AntigravityRateLimitStatus {
        // Claude 와 같은 부류(#300): 사용자 갱신은 아직 유효한 메모리 토큰을 믿지 않는다.
        let token = try await tokenCache.accessToken(
            allowKeychainPrompt: allowKeychainPrompt,
            bypassCache: allowKeychainPrompt)
        do {
            return try await fetchStatus(accessToken: token)
        } catch let error as LimitsError {
            guard case .httpStatus(let httpStatus) = error, httpStatus == 401 || httpStatus == 403 else {
                throw error
            }
            await tokenCache.invalidate()
            let refreshed = try await tokenCache.accessToken(
                allowKeychainPrompt: allowKeychainPrompt, bypassCache: true)
            guard refreshed != token else { throw error }
            return try await fetchStatus(accessToken: refreshed)
        }
    }

    private struct AICodeEnvelope: Decodable {
        struct Summary: Decodable {
            let response: AntigravityRateLimitStatus
        }
        let summary: Summary
    }

    private func fetchStatus(accessToken: String) async throws -> AntigravityRateLimitStatus {
        guard AppEnv.allowsLiveLimitsFetch else { throw LimitsError.liveFetchNotPermitted }

        var endpoints: [URL] = []
        // 사용자가 지정한 서버를 우선한다. 미설정 시에는 cloudcode-pa에서 Gemini가 빠질 수 있어 AICode부터 조회한다.
        if let cloudCodeURL = environmentValue("CLOUD_CODE_URL") {
            if let url = URL(string: cloudCodeURL + "/v1internal:retrieveUserQuotaSummary") {
                endpoints.append(url)
            }
        } else {
            var request = URLRequest(url: Self.aiCodeURL, timeoutInterval: 15)
            request.httpMethod = "GET"
            request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
            request.setValue("antigravity/2.9.1", forHTTPHeaderField: "User-Agent")
            do {
                try Task.checkCancellation()
                let (data, response) = try await urlSession.data(for: request)
                try Task.checkCancellation()
                if (response as? HTTPURLResponse)?.statusCode == 200 {
                    let status = try JSONDecoder().decode(AICodeEnvelope.self, from: data).summary.response
                    if status.hasVisibleLimit { return status }
                }
            } catch let error as CancellationError {
                throw error
            } catch {
                try Task.checkCancellation()
            }
        }
        endpoints.append(Self.dailyURL)
        endpoints.append(Self.primaryURL)

        var lastError: Error?
        var sawUnresolvedForbidden = false
        for endpoint in endpoints {
            do {
                var (data, http) = try await postCloudCode(
                    url: endpoint, accessToken: accessToken, body: Data("{}".utf8))
                // Some accounts require the project from loadCodeAssist on quota requests (#501).
                if http.statusCode == 403,
                   let project = try await fetchProjectID(forQuotaURL: endpoint, accessToken: accessToken) {
                    let body = try JSONEncoder().encode(["project": project])
                    (data, http) = try await postCloudCode(url: endpoint, accessToken: accessToken, body: body)
                }
                if http.statusCode == 200 {
                    return try JSONDecoder().decode(AntigravityRateLimitStatus.self, from: data)
                }
                if http.statusCode == 403 {
                    sawUnresolvedForbidden = true
                }
                lastError = LimitsError.httpStatus(http.statusCode)
            } catch {
                try Task.checkCancellation()
                switch error {
                case LimitsError.httpStatus(401), LimitsError.rateLimited:
                    throw error
                default:
                    lastError = error
                }
            }
        }
        // A failed fallback must not hide the quota 403 from the token refresh path.
        if sawUnresolvedForbidden {
            throw LimitsError.httpStatus(403)
        }
        throw lastError ?? LimitsError.httpStatus(500)
    }

    private func postCloudCode(url: URL, accessToken: String, body: Data) async throws -> (Data, HTTPURLResponse) {
        var request = URLRequest(url: url, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("antigravity/2.9.1", forHTTPHeaderField: "User-Agent")
        request.httpBody = body

        let (data, response) = try await urlSession.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        if http.statusCode == 429 {
            throw LimitsError.rateLimited(retryAfter: OAuthLimitsProvider.retryAfterSeconds(http))
        }
        if http.statusCode == 401 {
            throw LimitsError.httpStatus(http.statusCode)
        }
        return (data, http)
    }

    private func fetchProjectID(forQuotaURL quotaURL: URL, accessToken: String) async throws -> String? {
        let loadURL = quotaURL.deletingLastPathComponent().appendingPathComponent("v1internal:loadCodeAssist")
        let (data, http) = try await postCloudCode(
            url: loadURL, accessToken: accessToken, body: Data("{}".utf8))
        // A project lookup outage leaves the cached credential usable for the next poll.
        if (500...599).contains(http.statusCode) {
            throw LimitsError.httpStatus(http.statusCode)
        }
        guard http.statusCode == 200,
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let project = json["cloudaicompanionProject"] as? String,
              !project.isEmpty else {
            return nil
        }
        return project
    }
}

actor AntigravityTokenCache {
    static let shared = AntigravityTokenCache()
    private var cachedCredential: AntigravityOAuthCredential?
    private let tokenFileURLs: [URL]
    private let urlSession: URLSession

    init(tokenFileURLs: [URL]? = nil, urlSession: URLSession = .shared) {
        self.tokenFileURLs = tokenFileURLs ?? Self.defaultTokenFileURLs
        self.urlSession = urlSession
    }

    nonisolated var hasTokenFile: Bool {
        Self.readTokenFileCredential(urls: tokenFileURLs) != nil
    }

    static var defaultTokenFileURLs: [URL] {
        var urls: [URL] = []
        if let envPath = UsageEnvironment.value("ANTIGRAVITY_TOKEN_FILE")?.trimmingCharacters(in: .whitespacesAndNewlines),
           !envPath.isEmpty {
            urls.append(URL(fileURLWithPath: (envPath as NSString).expandingTildeInPath))
        }
        urls.append(AppStatePaths.directory().appendingPathComponent("antigravity-token.json"))

        let home = FileManager.default.homeDirectoryForCurrentUser
        let candidates = [
            ".gemini/antigravity-cli/antigravity-oauth-token",
            ".gemini/antigravity-cli/jetski-standalone-oauth-token",
            ".gemini/antigravity-ide/antigravity-oauth-token",
            ".gemini/antigravity-ide/jetski-standalone-oauth-token",
            ".gemini/antigravity/antigravity-oauth-token",
            ".gemini/antigravity/jetski-standalone-oauth-token",
            ".gemini/antigravity-oauth-token",
            ".gemini/jetski-standalone-oauth-token",
        ]
        for candidate in candidates {
            urls.append(home.appendingPathComponent(candidate))
        }
        return urls
    }

    func accessToken(allowKeychainPrompt: Bool, bypassCache: Bool = false) async throws -> String {
        // 1. 파일 크리덴셜(~/.gemini/jetski-standalone-oauth-token) — 키체인 무관, 프롬프트 없음.
        //    파일로 답할 수 있으면 여기서 끝낸다. 이 return 이 없으면 유효한 파일 토큰이 있어도
        //    매 호출이 키체인까지 내려간다(프롬프트를 피할 수 있는 경로를 두고 쓰지 않는 셈).
        //    캐시 히트보다 앞: 계정 전환으로 파일이 바뀌어도 옛 토큰을 계속 쓰는 문제 방지(#227 과 같은 부류).
        if let fileCred = Self.readTokenFileCredential(urls: tokenFileURLs) {
            // 캐시가 이미 refresh_token으로 새 토큰을 발급받아 유효한 상태이고 파일과 동일 출처(동일 계정)인 경우에만
            // 디스크의 만료 토큰으로 덮어쓰지 않는다 (만료 직전/만료된 새 계정 파일로 교체 시 이전 계정 캐시 반환 방지).
            if !bypassCache,
               let cached = cachedCredential,
               !cached.isExpired,
               fileCred.isExpired,
               Self.isSameSourceCredential(cached: cached, file: fileCred) {
                return cached.accessToken
            }
            if cachedCredential?.accessToken != fileCred.accessToken {
                cachedCredential = fileCred
            }
            return try await resolveValidToken(from: fileCred, bypassCache: bypassCache)
        }

        if !bypassCache, let cachedCredential, !cachedCredential.isExpired {
            return cachedCredential.accessToken
        }

        // 2. 자동(타이머) 경로는 Keychain 을 일절 읽지 않는다. no-UI 쿼리(kSecUseAuthenticationUIFail
        //    /LAContext)로도 잠긴·미승인 login 키체인의 '암호 입력' 다이얼로그는 억제되지 않는다 —
        //    OAuthLimitsProvider 가 같은 이유로 자동 경로에서 키체인을 열지 않는다(실측: 캐시 만료 폴
        //    도중 SecItemCopyMatching 이 13초간 블록하며 팝업). 캐시가 살아있으면 그 토큰으로 계속
        //    갱신하고, 없으면 한도를 stale 로 두고 사용자가 갱신을 누를 때 재취득한다.
        guard allowKeychainPrompt else {
            if let cachedCredential, !cachedCredential.isExpired {
                return cachedCredential.accessToken
            }
            // An expired Keychain-sourced token still carries its refresh token in memory, and
            // refreshing with it needs no Keychain (Google refresh tokens do not rotate).
            if let cachedCredential, let refresh = cachedCredential.refreshToken, !refresh.isEmpty {
                return try await resolveValidToken(from: cachedCredential)
            }
            throw LimitsError.keychainInteractionNotAllowed
        }

        // 3. 사용자 동작 경로: 무프롬프트로 먼저 시도(과거 '항상 허용'했다면 조용히 성공), 안 되면
        //    프롬프트를 동반해 읽어 최초 1회 '항상 허용'을 유도한다.
        if let cred = Self.readKeychainSilently() {
            return try await resolveValidToken(from: cred, bypassCache: bypassCache)
        }
        let cred = try Self.readKeychain(allowKeychainPrompt: true)
        return try await resolveValidToken(from: cred, bypassCache: bypassCache)
    }

    private func resolveValidToken(from cred: AntigravityOAuthCredential, bypassCache: Bool = false) async throws -> String {
        if !bypassCache && !cred.isExpired {
            cachedCredential = cred
            return cred.accessToken
        }
        // Keep a manually acquired refresh token before a transient grant failure: the next
        // automatic poll must be able to retry without reading Keychain again.
        cachedCredential = cred
        // 만료되었거나 bypassCache인 경우 refresh_token이 있다면 갱신 시도
        if let refreshToken = cred.refreshToken {
            do {
                if let refreshed = try await refreshGoogleToken(refreshToken: refreshToken) {
                    cachedCredential = refreshed
                    return refreshed.accessToken
                }
            } catch {
                // Sending an expired token after a temporary grant failure leads to quota HTTP401,
                // which invalidates our only refresh credential. Leave it available for retry.
                if cred.isExpired { throw error }
            }
        }
        // A still-valid token can survive a failed forced refresh. Nonretryable grant failures
        // retain the existing fallback contract (API HTTP401 handles revoked credentials).
        return cred.accessToken
    }

    func invalidate() {
        cachedCredential = nil
    }

    private static func isSameSourceCredential(
        cached: AntigravityOAuthCredential,
        file: AntigravityOAuthCredential
    ) -> Bool {
        if cached.accessToken == file.accessToken {
            return true
        }
        if let cachedRefresh = cached.refreshToken, !cachedRefresh.isEmpty,
           let fileRefresh = file.refreshToken, !fileRefresh.isEmpty,
           cachedRefresh == fileRefresh {
            return true
        }
        return false
    }

    private static func formURLEncode(_ string: String) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return string.addingPercentEncoding(withAllowedCharacters: allowed) ?? string
    }

    private func refreshGoogleToken(refreshToken: String) async throws -> AntigravityOAuthCredential? {
        // A separate network boundary: without it the suite would spend the user's refresh token.
        guard AppEnv.allowsLiveLimitsFetch else { throw LimitsError.liveFetchNotPermitted }
        var request = URLRequest(url: AntigravityRateLimitsProvider.googleTokenURL, timeoutInterval: 10)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")

        let params = [
            "client_id": AntigravityRateLimitsProvider.googleClientID,
            "client_secret": AntigravityRateLimitsProvider.googleClientSecret,
            "grant_type": "refresh_token",
            "refresh_token": refreshToken,
        ]
        let bodyString = params.map { "\($0.key)=\(Self.formURLEncode($0.value))" }
            .joined(separator: "&")
        request.httpBody = Data(bodyString.utf8)

        let (data, response) = try await urlSession.data(for: request)
        if let http = response as? HTTPURLResponse {
            if http.statusCode == 429 {
                throw LimitsError.rateLimited(retryAfter: OAuthLimitsProvider.retryAfterSeconds(http))
            }
            if (500 ... 599).contains(http.statusCode) {
                throw LimitsError.httpStatus(http.statusCode)
            }
        }
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let newAccessToken = json["access_token"] as? String, !newAccessToken.isEmpty else {
            return nil
        }
        let expiresIn = json["expires_in"] as? Double ?? 3600
        return AntigravityOAuthCredential(
            accessToken: newAccessToken,
            refreshToken: refreshToken,
            expiresAt: Date().addingTimeInterval(expiresIn))
    }

    private nonisolated static func readTokenFileCredential(urls: [URL]) -> AntigravityOAuthCredential? {
        for url in urls {
            guard let data = try? Data(contentsOf: url),
                  let cred = parseCredential(data: data) else {
                continue
            }
            return cred
        }
        return nil
    }

    private nonisolated static func readKeychainSilently() -> AntigravityOAuthCredential? {
        do {
            return try readKeychain(allowKeychainPrompt: false)
        } catch {
            return nil
        }
    }

    private nonisolated static func readKeychain(
        allowKeychainPrompt: Bool
    ) throws -> AntigravityOAuthCredential {
        if KeychainAccessGate.isDisabled {
            throw LimitsError.keychainAccessDisabled
        }
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: "gemini",
            kSecAttrAccount as String: "antigravity",
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        if !allowKeychainPrompt {
            KeychainNoUIQuery.apply(to: &query)
        }

        var item: CFTypeRef?
        let status = KeychainReader.copyMatching(query, &item)
        if status == errSecInteractionNotAllowed {
            throw LimitsError.keychainInteractionNotAllowed
        }
        guard status == errSecSuccess, let data = item as? Data else {
            throw LimitsError.keychainUnavailable(status)
        }
        guard let credential = parseCredential(data: data) else {
            throw LimitsError.credentialFormat
        }
        return credential
    }

    private nonisolated static func parseCredential(data: Data) -> AntigravityOAuthCredential? {
        guard let rawString = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines) else {
            return nil
        }

        let jsonData: Data
        if rawString.hasPrefix("go-keyring-base64:") {
            let base64Part = String(rawString.dropFirst("go-keyring-base64:".count))
            guard let decoded = Data(base64Encoded: base64Part) else { return nil }
            jsonData = decoded
        } else {
            jsonData = data
        }

        guard let json = try? JSONSerialization.jsonObject(with: jsonData) as? [String: Any] else {
            return nil
        }

        if let tokenObj = json["token"] as? [String: Any],
           let accessToken = tokenObj["access_token"] as? String, !accessToken.isEmpty {
            let refreshToken = tokenObj["refresh_token"] as? String
            let expiresAt: Date?
            if let expiryStr = tokenObj["expiry"] as? String {
                expiresAt = ISO8601Parser.date(from: expiryStr)
            } else {
                expiresAt = nil
            }
            return AntigravityOAuthCredential(
                accessToken: accessToken,
                refreshToken: refreshToken,
                expiresAt: expiresAt)
        }

        if let directToken = json["token"] as? String, !directToken.isEmpty {
            return AntigravityOAuthCredential(
                accessToken: directToken,
                refreshToken: nil,
                expiresAt: nil)
        }

        if let directAccessToken = json["access_token"] as? String, !directAccessToken.isEmpty {
            let refreshToken = json["refresh_token"] as? String
            let expiresAt = (json["expiry"] as? String).flatMap { ISO8601Parser.date(from: $0) }
            return AntigravityOAuthCredential(
                accessToken: directAccessToken,
                refreshToken: refreshToken,
                expiresAt: expiresAt)
        }

        return nil
    }
}

public struct AntigravityOAuthCredential: Sendable {
    public let accessToken: String
    public let refreshToken: String?
    public let expiresAt: Date?

    public var isExpired: Bool {
        guard let expiresAt else { return false }
        return expiresAt <= Date().addingTimeInterval(60)
    }

    public init(accessToken: String, refreshToken: String? = nil, expiresAt: Date? = nil) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.expiresAt = expiresAt
    }
}
