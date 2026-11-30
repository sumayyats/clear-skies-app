import Foundation

// A city from the bundled cities file (GeoNames subset, CC BY 4.0).
// CITY LEVEL ONLY: we store the city centre. If you tap "Use my location" the phone's position is used
// once to find the nearest city and is then dropped (see CityLocator).

struct City: Identifiable, Hashable, Codable {
    var name: String
    var region: String?
    var countryCode: String
    var lat: Double
    var lng: Double

    var id: String { "\(countryCode)-\(name)-\(region ?? "")" }

    /// "Palangka Raya, Central Kalimantan"
    var displayName: String {
        [name, region].compactMap { $0 }.joined(separator: ", ")
    }
}
