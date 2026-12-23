import Foundation

// The words of a letter. People write only the middle: the app adds "Dear stranger," above it and
// "— someone from London" under it. Letters are anonymous, so there is never a name.

enum LetterText {
    /// The database allows 400 too (migration_004).
    static let limit = 400

    static var greeting: String { String(localized: "Dear stranger,") }
    static func signature(city: String) -> String { String(localized: "— someone from \(city)") }

    /// Counted the way the database counts. (Some emoji look like one character but are stored as several.)
    static func length(_ text: String) -> Int { text.unicodeScalars.count }

    /// The text, cut at the end if it is too long. Never cuts an emoji in half.
    static func limited(_ text: String) -> String {
        guard length(text) > limit else { return text }
        var kept = "", used = 0
        for character in text {
            used += character.unicodeScalars.count
            if used > limit { break }
            kept.append(character)
        }
        return kept
    }
}

extension Sky {
    /// The letter that came with this sky. Nil when there is only a photo.
    var letter: String? {
        guard let text = note?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }

    /// True when it was posted from this city. (Skies carry the city's centre point, so the same city is
    /// never more than a few kilometres off, even if the list of cities is updated.)
    func isFrom(_ city: City) -> Bool {
        GeoDistance.km(from: city, toLat: lat, lng: lng) < 5
    }
}

extension Sequence where Element == Sky {
    /// The letters posted from these cities, newest first.
    func letters(from cities: [City]) -> [Sky] {
        filter { sky in sky.letter != nil && cities.contains { sky.isFrom($0) } }
            .sorted { $0.createdAt > $1.createdAt }
    }
}
