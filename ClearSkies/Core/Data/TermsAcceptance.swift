import Foundation
import Observation

// Remembers that you agreed to the community rules (App Review 1.2 asks for this before the
// first post). Stored ONLY on this device. If the rules change in a way that matters, raise
// `currentVersion` and everyone is asked to agree again.

@Observable
final class TermsAcceptance {
    static let currentVersion = 1

    private let key = "acceptedTermsVersion"
    @ObservationIgnored private let defaults: UserDefaults

    private(set) var acceptedVersion: Int

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        acceptedVersion = defaults.integer(forKey: key)     // 0 when nothing is stored
    }

    var hasAccepted: Bool { acceptedVersion >= Self.currentVersion }

    func accept() {
        acceptedVersion = Self.currentVersion
        defaults.set(Self.currentVersion, forKey: key)
    }
}
