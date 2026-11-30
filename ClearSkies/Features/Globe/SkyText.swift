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
