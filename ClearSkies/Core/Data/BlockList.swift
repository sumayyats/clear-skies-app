import Foundation

// People you have blocked. Stored ONLY on this device (App Review requires a Block option).
// Posts by blocked authors are hidden from the globe and the list.

final class BlockList {
    /// Someone you blocked. Letters are anonymous, so all we can show is the city of the post you blocked.
    struct Person: Identifiable, Equatable {
        let id: UUID
        let city: String?
    }

    private let key = "blockedAuthorIDs"
    private let citiesKey = "blockedAuthorCities"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var all: Set<UUID> {
        let strings = defaults.stringArray(forKey: key) ?? []
        return Set(strings.compactMap(UUID.init(uuidString:)))
    }

    /// Everyone you blocked, in a steady order, for the list in Settings.
    var people: [Person] {
        let cities = self.cities
        return all.map { Person(id: $0, city: cities[$0.uuidString]) }
            .sorted { ($0.city ?? "", $0.id.uuidString) < ($1.city ?? "", $1.id.uuidString) }
    }

    /// Author id to city name.
    private var cities: [String: String] { defaults.dictionary(forKey: citiesKey) as? [String: String] ?? [:] }

    func remember(city: String, for id: UUID) {
        var current = cities
        current[id.uuidString] = city
        defaults.set(current, forKey: citiesKey)
    }

    func contains(_ id: UUID) -> Bool { all.contains(id) }

    func add(_ id: UUID) {
        var current = all
        current.insert(id)
        defaults.set(current.map(\.uuidString).sorted(), forKey: key)
    }

    func remove(_ id: UUID) {
        var current = all
        current.remove(id)
        defaults.set(current.map(\.uuidString).sorted(), forKey: key)
        var places = cities
        places[id.uuidString] = nil
        defaults.set(places, forKey: citiesKey)
    }
}
