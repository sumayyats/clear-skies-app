import Foundation

// A place you opened: a city, and the skies people posted around it. Used by the place sheet.

struct Place: Identifiable {
    let id = UUID()
    var city: City
    var skies: [Sky]        // newest first, may be empty (a city you searched for)

    /// Skies this close to a searched city count as "nearby".
    static let nearbyKm = 60.0

    /// From a bubble. Named after the city most of its skies come from.
    init?(skies: [Sky]) {
        let newestFirst = skies.sorted { $0.createdAt > $1.createdAt }
        let title = AreaSummary(skies: newestFirst).title
        guard let sky = newestFirst.first(where: { $0.city == title }) else { return nil }
        self.city = City(name: sky.city, region: sky.region, countryCode: sky.countryCode, lat: sky.lat, lng: sky.lng)
        self.skies = newestFirst
    }

    /// From the search.
    init(city: City, among skies: [Sky]) {
        self.city = city
        self.skies = skies
            .filter { GeoDistance.km(from: city, toLat: $0.lat, lng: $0.lng) <= Self.nearbyKm }
            .sorted { $0.createdAt > $1.createdAt }
    }

    var hasSamples: Bool { skies.contains(where: \.isSample) }
}
