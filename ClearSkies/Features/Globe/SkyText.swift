import Foundation

// Small text helpers shared by pins, cards and the sheet.

enum SkyText {
    /// "2 hours ago"
    static func postedAgo(_ date: Date, now: Date = Date()) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: date, relativeTo: now)
    }

    /// "Haze in Pekanbaru, Indonesia, 2 hours ago" (for VoiceOver)
    static func spokenSummary(_ sky: Sky) -> String {
        let sample = sky.isSample ? "Sample. " : ""
        return "\(sample)\(sky.condition.spokenName) in \(sky.city), \(CountryFlag.name(for: sky.countryCode)), \(postedAgo(sky.createdAt))"
    }

    /// "About 120 km from London": how far a sky is from your home city (Settings > Home city).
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

    /// The short version for photos and lists: "Just now", "5m ago", "2h ago", "Yesterday", "3d ago".
    static func shortAgo(_ date: Date, now: Date = Date()) -> String {
        let minutes = Int(now.timeIntervalSince(date) / 60)
        switch minutes {
        case ..<1: return String(localized: "Just now")
        case ..<60: return String(localized: "\(minutes)m ago")
        case ..<(24 * 60): return String(localized: "\(minutes / 60)h ago")
        case ..<(48 * 60): return String(localized: "Yesterday")
        default: return String(localized: "\(minutes / (24 * 60))d ago")
        }
    }

    /// "3 new letters", "1 new letter", "No new letters"
    static func newLetters(_ count: Int) -> String {
        switch count {
        case 0: String(localized: "No new letters")
        case 1: String(localized: "1 new letter")
        default: String(localized: "\(count) new letters")
        }
    }

    /// AQI number to its US AQI level.
    static func airQualityLevel(for aqi: Int) -> AirQualityLevel {
        switch aqi {
        case ..<51: .good
        case 51...100: .moderate
        case 101...150: .sensitive
        case 151...200: .unhealthy
        case 201...300: .veryUnhealthy
        default: .hazardous
        }
    }
}

extension Sky {
    /// "8° Cloudy", or just "Cloudy" when we don't know the temperature it was posted in.
    var conditionLine: String {
        guard let temperatureC else { return condition.spokenName }
        return "\(LocalWeatherPill.temperature(temperatureC)) \(condition.spokenName)"
    }
}
