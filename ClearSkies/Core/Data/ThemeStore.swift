import Foundation
import Observation

// Remembers which theme you picked. Stored ONLY on this device.
//
// By default there is NO pick ("automatic"): the app follows the phone. Light mode shows Clear Day,
// dark mode shows Night. Choosing a theme yourself overrides that until you choose "Match my phone" again.

@Observable
final class ThemeStore {
    private let key = "globeTheme"
    @ObservationIgnored private let defaults: UserDefaults

    /// The theme you picked yourself, or nil for "Match my phone".
    private(set) var choice: GlobeTheme?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // A missing or unknown value just means automatic: it can never crash.
        choice = defaults.string(forKey: key).flatMap(GlobeTheme.init(rawValue:))
    }

    var isAutomatic: Bool { choice == nil }

    /// The theme to show right now, given whether the phone is in dark mode.
    func resolved(systemIsDark: Bool) -> GlobeTheme {
        choice ?? (systemIsDark ? .night : .clearDay)
    }

    func select(_ theme: GlobeTheme) {
        choice = theme
        defaults.set(theme.rawValue, forKey: key)
    }

    /// Back to following the phone.
    func useAutomatic() {
        choice = nil
        defaults.removeObject(forKey: key)
    }
}
