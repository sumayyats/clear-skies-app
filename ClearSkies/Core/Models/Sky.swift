import Foundation

// One posted sky: a photo, where it was taken (city level only) and how it looked.
// Property names match the database columns, written in camelCase
// (created_at becomes createdAt). The network layer converts between the two.

enum SkyStatus: String, Codable {
    case pending, approved, rejected, archived
}

enum SkyTag: String, CaseIterable, Codable, Identifiable {
    case smokeSmell = "smoke_smell"
    case ashFalling = "ash_falling"
    case schoolsClosed = "schools_closed"
    case animalsAffected = "animals_affected"
    case fireNearby = "fire_nearby"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .smokeSmell: "Smoke smell"
        case .ashFalling: "Ash falling"
        case .schoolsClosed: "Schools closed"
        case .animalsAffected: "Animals affected"
        case .fireNearby: "Fire nearby"
        }
    }
}

struct Sky: Identifiable, Hashable, Codable {
    var id: UUID
    var createdAt: Date
    var authorId: UUID
    var city: String
    var region: String?
    var countryCode: String        // two letters, e.g. "ID"
    var lat: Double                // the CITY centre, never an exact location
    var lng: Double
    var photoPath: String
    var condition: SkyCondition
    var note: String?
    var aqi: Int?
    var tags: [String]
    var status: SkyStatus
    /// True only for the fake pins shown behind the debug flag. They are always labelled "Sample".
    var isSample = false
    /// The picture a sample uses (an image in Assets.xcassets/SamplePhotos). Always nil for real skies.
    var samplePhoto: String?

    enum CodingKeys: String, CodingKey {
        case id, createdAt, authorId, city, region, countryCode, lat, lng
        case photoPath, condition, note, aqi, tags, status
    }
}

/// What the app sends when someone posts. The server fills in id, date, author and status.
struct NewSky {
    var city: City
    var condition: SkyCondition
    var note: String?
    var aqi: Int?
    var tags: Set<SkyTag> = []
    var photoJPEG: Data
}
