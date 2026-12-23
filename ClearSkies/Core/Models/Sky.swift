import Foundation

// One posted sky: a photo, where it was taken (city level only) and how it looked.
// Property names match the database columns, written in camelCase
// (created_at becomes createdAt). The network layer converts between the two.

enum SkyStatus: String, Codable {
    case pending, approved, rejected, archived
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
    var note: String?              // the letter, if they wrote one
    var aqi: Int?                  // the city's air quality (US AQI) when it was posted
    var tags: [String]             // from the first version of the app; no longer asked or shown
    var status: SkyStatus
    /// True only for the fake pins shown behind the debug flag. They are always labelled "Sample".
    var isSample = false
    /// The picture a sample uses (an image in Assets.xcassets/SamplePhotos). Always nil for real skies.
    var samplePhoto: String?
    /// The city's temperature when it was posted. Nil means "we don't know".
    var temperatureC: Double?
    /// A small copy of the photo, for bubbles and lists. Older posts don't have one.
    var thumbPath: String?

    enum CodingKeys: String, CodingKey {
        case id, createdAt, authorId, city, region, countryCode, lat, lng
        case photoPath, condition, note, aqi, tags, status, temperatureC, thumbPath
    }
}

/// What the app sends when someone posts. The server fills in id, date, author and status.
struct NewSky {
    var city: City
    var condition: SkyCondition
    var note: String?
    var aqi: Int?
    var temperatureC: Double?
    var photoJPEG: Data
    var thumbJPEG: Data?
}
