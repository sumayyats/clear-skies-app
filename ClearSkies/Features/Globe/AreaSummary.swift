import Foundation

// A few plain facts about a group of skies: what to call it, how many cities it holds, where its middle is.

struct AreaSummary {
    let skies: [Sky]

    /// The most common city name (newest wins a tie).
    var title: String {
        let newestFirst = skies.sorted { $0.createdAt > $1.createdAt }
        var tally: [String: Int] = [:]
        for sky in newestFirst { tally[sky.city, default: 0] += 1 }
        let top = tally.values.max() ?? 0
        return newestFirst.first { tally[$0.city] == top }?.city ?? ""
    }

    var cityCount: Int { Set(skies.map(\.city)).count }

    /// The middle of the skies, as latitude and longitude (degrees), for zooming in on them.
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
