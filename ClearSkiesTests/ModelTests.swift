import Testing
import Foundation
@testable import ClearSkies

// Tests for the small data types.

struct ModelTests {
    @Test func conditionsMatchTheDatabaseValues() {
        // These exact words are stored in the database, so they must never change by accident.
        #expect(SkyCondition.allCases.map(\.rawValue) == ["clear", "cloudy", "rain", "heavy_rain", "wind", "flood",
                                                              "haze", "smoke_or_ash", "fire", "dry_spell"])
    }

    @Test func skyTagsMatchTheDatabaseValues() {
        #expect(SkyTag.allCases.map(\.rawValue) ==
                ["smoke_smell", "ash_falling", "schools_closed", "animals_affected", "fire_nearby"])
    }

    @Test func cityDisplayNameJoinsNameAndRegion() {
        let withRegion = City(name: "Palangka Raya", region: "Central Kalimantan", countryCode: "ID", lat: -2.21, lng: 113.92)
        #expect(withRegion.displayName == "Palangka Raya, Central Kalimantan")
        let without = City(name: "Singapore", region: nil, countryCode: "SG", lat: 1.35, lng: 103.82)
        #expect(without.displayName == "Singapore")
    }

    @Test func skyDecodesFromDatabaseJSON() throws {
        let json = """
        [{"id":"11111111-1111-1111-1111-111111111111","created_at":"2026-06-01T10:00:00.123Z",
          "author_id":"22222222-2222-2222-2222-222222222222","city":"Pekanbaru","region":"Riau",
          "country_code":"ID","lat":0.51,"lng":101.45,"photo_path":"a/b.jpg","condition":"smoke_or_ash",
          "note":null,"aqi":180,"tags":["smoke_smell"],"status":"approved"}]
        """.data(using: .utf8)!
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .iso8601WithFractions
        let skies = try decoder.decode([Sky].self, from: json)
        #expect(skies.count == 1)
        #expect(skies[0].condition == .smokeOrAsh)
        #expect(skies[0].countryCode == "ID")
        #expect(skies[0].aqi == 180)
    }
}

private extension JSONDecoder.DateDecodingStrategy {
    static var iso8601WithFractions: JSONDecoder.DateDecodingStrategy {
        .custom { decoder in
            let text = try decoder.singleValueContainer().decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            guard let date = formatter.date(from: text) else {
                throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: text))
            }
            return date
        }
    }
}
