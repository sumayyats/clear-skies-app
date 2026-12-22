import Foundation
import Observation

// The places you bookmarked. Stored ONLY on this phone, as cities from the map (never your position).

@Observable
final class SavedPlaces {
    private let key = "savedPlaces"
    @ObservationIgnored private let defaults: UserDefaults

    /// Newest first.
    private(set) var cities: [City] = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // A missing or broken saved value just means "nothing saved": it can never crash.
        cities = defaults.data(forKey: key).flatMap { try? JSONDecoder().decode([City].self, from: $0) } ?? []
    }

    func contains(_ city: City) -> Bool { cities.contains { $0.id == city.id } }

    /// Saves the city, or removes it if it was saved already.
    func toggle(_ city: City) {
        if contains(city) { cities.removeAll { $0.id == city.id } } else { cities.insert(city, at: 0) }
        if let data = try? JSONEncoder().encode(cities) { defaults.set(data, forKey: key) }
    }
}
