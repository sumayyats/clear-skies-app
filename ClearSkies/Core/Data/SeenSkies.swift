import Foundation
import Observation

// Which skies you have already watched. Stored ONLY on this device.
// The number on a map bubble counts the skies you haven't seen yet ("new updates"),
// and it goes away once you've watched them in the story viewer.

@Observable
final class SeenSkies {
    private let key = "seenSkyIDs"
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var order: [UUID] = []     // oldest first, so we can trim
    private let limit = 1000                                // keeps the stored list small

    /// The ids you have seen. Reading this in a view makes the view redraw when it changes.
    private(set) var ids: Set<UUID> = []

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        // Reading defaults is wrapped so a bad value can never crash the app.
        let strings = defaults.stringArray(forKey: key) ?? []
        order = strings.compactMap(UUID.init(uuidString:))
        ids = Set(order)
    }

    func contains(_ id: UUID) -> Bool { ids.contains(id) }

    func mark(_ id: UUID) {
        guard !ids.contains(id) else { return }
        ids.insert(id)
        order.append(id)
        if order.count > limit {
            let dropped = order.prefix(order.count - limit)
            order.removeFirst(dropped.count)
            ids.subtract(dropped)
        }
        defaults.set(order.map(\.uuidString), forKey: key)
    }
}
