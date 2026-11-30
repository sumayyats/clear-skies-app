import Foundation

// Settings that can change between your machine and the App Store build.
//
// SECRETS: the Supabase project URL and the public "anon" key live in
// `Resources/Config.plist`, which is git-ignored (never committed). Copy
// `Config.example.plist` to `Config.plist` and fill it in. If the file is missing or empty
// the app runs in MOCK mode with fake in-memory data, so you can work without a backend.
// Only the public anon key ever goes in the app. NEVER the service-role key.

enum AppConfig {
    // MARK: Backend (read from Config.plist)

    static let supabaseURL: URL? = value(for: "SupabaseURL").flatMap { URL(string: $0) }
    static let supabaseAnonKey: String? = value(for: "SupabaseAnonKey")

    /// True when there is no backend configured: the app uses fake in-memory data.
    static var isMockMode: Bool { supabaseURL == nil || supabaseAnonKey == nil }

    // MARK: Links and contact (placeholders: see TODO.md)

    /// Link to the Orangi's Clear Skies game. TODO: put the real URL here.
    static let gameURL = URL(string: "https://example.com/orangis-clear-skies")!
    /// What "Share Clear Skies" sends. TODO: the App Store link once the app exists.
    static let shareURL = URL(string: "https://example.com/clear-skies")!
    /// TODO: your real support email.
    static let supportEmail = "support@example.com"
    /// TODO: real privacy policy and terms pages (App Review needs them).
    static let privacyPolicyURL = URL(string: "https://example.com/privacy")!
    static let termsURL = URL(string: "https://example.com/terms")!

    // MARK: Debug

    /// Fake "Sample" pins on the globe, only ever in debug builds and only in mock mode.
    static var showSampleSkies: Bool {
        #if DEBUG
        return isMockMode
        #else
        return false
        #endif
    }

    // MARK: Reading the plist safely

    private static func value(for key: String) -> String? {
        guard
            let url = Bundle.main.url(forResource: "Config", withExtension: "plist"),
            let dict = NSDictionary(contentsOf: url) as? [String: Any],
            let raw = dict[key] as? String
        else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return (trimmed.isEmpty || trimmed.hasPrefix("YOUR_")) ? nil : trimmed
    }
}
