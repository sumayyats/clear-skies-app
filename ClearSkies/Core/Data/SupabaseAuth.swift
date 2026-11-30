import Foundation
import Security

// Anonymous sign-in, behind the scenes. Nobody makes an account: the first time someone
// posts, Supabase gives this phone an anonymous user id plus a short-lived "access token".
// We keep the tokens in the Keychain (the phone's secure password store), never in plain files,
// and refresh them when they expire.

final class SupabaseAuth {
    struct Session: Codable {
        var accessToken: String
        var refreshToken: String
        var expiresAt: Date
        var userId: UUID
    }

    private let baseURL: URL
    private let anonKey: String
    private let session: URLSession
    private let keychainKey = "supabase.session"

    init(baseURL: URL, anonKey: String, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.anonKey = anonKey
        self.session = session
    }

    /// A session that is good for at least another minute: reuses, refreshes, or signs in.
    func validSession() async throws -> Session {
        if let saved = load() {
            if saved.expiresAt > Date().addingTimeInterval(60) { return saved }
            if let refreshed = try? await refresh(saved.refreshToken) { return refreshed }
        }
        return try await signInAnonymously()
    }

    // MARK: Network calls

    private func signInAnonymously() async throws -> Session {
        try await tokenRequest(path: "auth/v1/signup", query: nil, body: ["data": [String: String]()])
    }

    private func refresh(_ refreshToken: String) async throws -> Session {
        try await tokenRequest(path: "auth/v1/token",
                               query: [URLQueryItem(name: "grant_type", value: "refresh_token")],
                               body: ["refresh_token": refreshToken])
    }

    private struct TokenResponse: Decodable {
        struct User: Decodable { let id: UUID }
        let accessToken: String
        let refreshToken: String
        let expiresIn: Int
        let user: User
    }

    private func tokenRequest(path: String, query: [URLQueryItem]?, body: [String: Any]) async throws -> Session {
        var comps = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        comps.queryItems = query
        var request = URLRequest(url: comps.url!)
        request.httpMethod = "POST"
        request.setValue(anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await session.data(for: request)
        try SupabaseHTTP.check(response, data)
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let token = try decoder.decode(TokenResponse.self, from: data)
        let saved = Session(accessToken: token.accessToken, refreshToken: token.refreshToken,
                            expiresAt: Date().addingTimeInterval(TimeInterval(token.expiresIn)),
                            userId: token.user.id)
        save(saved)
        return saved
    }

    // MARK: Keychain

    private func load() -> Session? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword, kSecAttrAccount: keychainKey,
            kSecReturnData: true, kSecMatchLimit: kSecMatchLimitOne,
        ]
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(Session.self, from: data)
    }

    private func save(_ value: Session) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        let base: [CFString: Any] = [kSecClass: kSecClassGenericPassword, kSecAttrAccount: keychainKey]
        SecItemDelete(base as CFDictionary)
        var add = base
        add[kSecValueData] = data
        add[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlock
        SecItemAdd(add as CFDictionary, nil)
    }
}

/// Shared helper: turns a failed web response into a friendly error.
enum SupabaseHTTP {
    static func check(_ response: URLResponse, _ data: Data) throws {
        guard let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) else { return }
        // Supabase sends {"message": "..."} (or "msg" / "error_description") when something goes wrong.
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let message = (json["message"] ?? json["msg"] ?? json["error_description"]) as? String {
            throw SkyRepositoryError.server(message)
        }
        throw SkyRepositoryError.badResponse(http.statusCode)
    }
}
