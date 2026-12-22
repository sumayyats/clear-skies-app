import Foundation
import Observation

// Your "home city": the one city the weather pill shows and the "km away" line measures from.
// Stored ONLY on this phone, and only as a city from our list (its centre point), never your position.
//
// It can be set two ways:
//  - picked by hand in Settings > Home city (then it stays put, even if you travel), or
//  - found with "Use my location" (then the app may quietly refresh it on launch if you move to another city).

@Observable
final class HomeCityStore {
    // "homeCity" is the same key the weather pill used before this setting existed,
    // so anyone who already tapped "Use my location" keeps their city.
    private let cityKey = "homeCity"
    private let byHandKey = "homeCityPickedByHand"
    @ObservationIgnored private let defaults: UserDefaults

    /// Your home city, or nil if you haven't set one.
    private(set) var city: City?
    /// True when you picked the city yourself in Settings (so location never replaces it).
    private(set) var isPickedByHand: Bool

    /// `sample` is only for the sample skies: it is used when nothing is saved, and never saved itself.
    init(defaults: UserDefaults = .standard, sample: City? = nil) {
        self.defaults = defaults
        // A missing or broken saved value just means "no home city": it can never crash.
        // `savedCity` is a plain local copy: Swift doesn't let us read `city` until every property has a value.
        let savedCity = defaults.data(forKey: cityKey).flatMap { try? JSONDecoder().decode(City.self, from: $0) }
        city = savedCity ?? sample
        // The sample counts as picked by hand, so the phone's location doesn't replace it.
        isPickedByHand = savedCity == nil ? sample != nil : defaults.bool(forKey: byHandKey)
    }

    /// Saves a new home city. `byHand` is true when it was chosen in Settings.
    func set(_ newCity: City, byHand: Bool) {
        guard let data = try? JSONEncoder().encode(newCity) else { return }
        city = newCity
        isPickedByHand = byHand
        defaults.set(data, forKey: cityKey)
        defaults.set(byHand, forKey: byHandKey)
    }

    /// Forgets the home city completely.
    func clear() {
        city = nil
        isPickedByHand = false
        defaults.removeObject(forKey: cityKey)
        defaults.removeObject(forKey: byHandKey)
    }
}
