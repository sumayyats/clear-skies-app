import Foundation

// Which skies the globe shows: a time window (default: last 7 days) and an optional country.

struct GlobeFilter: Equatable {
    enum Window: String, CaseIterable, Identifiable {
        case day, week, all
        var id: String { rawValue }
        var title: String {
            switch self {
            case .day: "Last 24 hours"
            case .week: "Last 7 days"
            case .all: "All time"
            }
        }
        var seconds: TimeInterval? {
            switch self {
            case .day: 24 * 3600
            case .week: 7 * 24 * 3600
            case .all: nil
            }
        }
    }

    var window: Window = .week
    var country: String? = nil     // ISO code, nil = all countries

    var isDefault: Bool { window == .week && country == nil }

    func apply(to skies: [Sky], now: Date = Date()) -> [Sky] {
        skies.filter { sky in
            if let seconds = window.seconds, now.timeIntervalSince(sky.createdAt) > seconds { return false }
            if let country, sky.countryCode != country { return false }
            return true
        }
    }
}
