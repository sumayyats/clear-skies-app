import Foundation

// Small text helpers shared by pins, cards and the sheet.

enum SkyText {
    /// "2 hours ago"
    static func postedAgo(_ date: Date, now: Date = Date()) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: now)
    }

    /// "Hazy sky in Pekanbaru, Indonesia, 2 hours ago" (for VoiceOver)
    static func spokenSummary(_ sky: Sky) -> String {
        let sample = sky.isSample ? "Sample. " : ""
        return "\(sample)\(sky.hazeLevel.spokenName) sky in \(sky.city), \(CountryFlag.name(for: sky.countryCode)), \(postedAgo(sky.createdAt))"
    }

    /// "About 120 km from Kuching": how far a sky is from your home city (Settings > Home city).
    /// Nil when you haven't set a home city, so the line simply doesn't show.
    /// Both points are city centres, so the number is rounded: to the nearest km under 100 km,
    /// to the nearest 10 km above that. Under 5 km means it's your own city.
    static func distanceFromHome(_ sky: Sky, home: City?, locale: Locale = .current) -> String? {
        guard let home else { return nil }
        let km = GeoDistance.km(from: home, toLat: sky.lat, lng: sky.lng)
        if km < 5 { return String(localized: "In your home city") }
        let rounded = km < 100 ? km.rounded() : (km / 10).rounded() * 10
        let number = rounded.formatted(.number.locale(locale).precision(.fractionLength(0)))
        return String(localized: "About \(number) km from \(home.name)")
    }

    /// AQI number to the well-known US AQI category names used in our chips.
    static func airQualityLevel(for aqi: Int) -> AirQualityLevel {
        switch aqi {
        case ..<51: .good
        case 51...100: .moderate
        case 101...200: .unhealthy
        default: .hazardous
        }
    }
}
