import Foundation

// People you have blocked. Stored ONLY on this device (App Review requires a Block option).
// Posts by blocked authors are hidden from the globe and the list.

final class BlockList {
    private let key = "blockedAuthorIDs"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var all: Set<UUID> {
        let strings = defaults.stringArray(forKey: key) ?? []
        return Set(strings.compactMap(UUID.init(uuidString:)))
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
    }
}
