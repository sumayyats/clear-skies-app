import Foundation

// What the "preview page" says about an area: the skies that were tapped, boiled down to a
// few plain facts. Everything here is counted from the real posts. Nothing is guessed.

struct AreaSummary {
    let skies: [Sky]

    /// How many skies show each sky condition.
    var counts: [SkyCondition: Int] {
        Dictionary(skies.map { ($0.condition, 1) }, uniquingKeysWith: +)
    }

    /// The most common look. If two are tied, the one posted most recently wins.
    var dominant: SkyCondition {
        let tally = counts
        let top = tally.values.max() ?? 0
        return skies.sorted { $0.createdAt > $1.createdAt }
            .first { tally[$0.condition] == top }?.condition ?? .clear
    }

    var dominantCount: Int { counts[dominant] ?? 0 }

    /// True only when more than half of the skies share one condition, so we never say "mostly" for a tie.
    var hasMajority: Bool { dominantCount * 2 > skies.count }

    var latest: Date? { skies.map(\.createdAt).max() }

    /// Average of the air quality numbers people shared (most posts won't have one).
    var averageAQI: Int? {
        let values = skies.compactMap(\.aqi)
        guard !values.isEmpty else { return nil }
        return Int((Double(values.reduce(0, +)) / Double(values.count)).rounded())
    }

    var aqiCount: Int { skies.compactMap(\.aqi).count }

    /// The most common city name (newest wins a tie).
    var title: String {
        let newestFirst = skies.sorted { $0.createdAt > $1.createdAt }
        var tally: [String: Int] = [:]
        for sky in newestFirst { tally[sky.city, default: 0] += 1 }
        let top = tally.values.max() ?? 0
        return newestFirst.first { tally[$0.city] == top }?.city ?? ""
    }

    var cityCount: Int { Set(skies.map(\.city)).count }

    /// Country codes, most common first.
    var countryCodes: [String] {
        var tally: [String: Int] = [:]
        for sky in skies { tally[sky.countryCode, default: 0] += 1 }
        return tally.sorted { $0.value != $1.value ? $0.value > $1.value : $0.key < $1.key }.map(\.key)
    }

    /// The newest real note (never the made-up text on sample skies).
    var latestNote: String? {
        skies.filter { !$0.isSample }
            .sorted { $0.createdAt > $1.createdAt }
            .compactMap(\.note)
            .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }

    var allSamples: Bool { !skies.isEmpty && skies.allSatisfy(\.isSample) }

    /// The middle of the skies, as latitude and longitude (degrees), for "Zoom in here".
    var center: (lat: Double, lng: Double) {
        guard !skies.isEmpty else { return (0, 0) }
        // Averaging the 3D points (not the raw numbers) keeps it right near the date line.
        var sum = SIMD3<Double>(0, 0, 0)
        for sky in skies { sum += GlobeMath.unitVector(lat: sky.lat, lng: sky.lng) }
        let n = (sum.x * sum.x + sum.y * sum.y + sum.z * sum.z).squareRoot()
        guard n > 0.0001 else { return (skies[0].lat, skies[0].lng) }
        let v = sum / n
        return (asin(v.y) * 180 / .pi, atan2(v.x, v.z) * 180 / .pi)
    }
}
