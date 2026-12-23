import Foundation

// The suggestion on the back of the photo: "Take an umbrella and wear waterproof shoes."
// It goes by the weather when the photo was taken, so the paper calls it "For a sky like this",
// not advice for today. The wording follows public-health pages listed in TODO.md; check there before changing it.
// The same list is drawn in Figma ("05 Suggestions by weather").

enum WeatherTip {
    /// Where "very cold", "cool" and so on begin, in °C.
    static let freezing = 0.0, coldRain = 5.0, cool = 10.0, veryHot = 32.0
    /// Above this air quality number (US AQI) we never suggest going out.
    static let cleanAir = 100

    static func text(for sky: Sky) -> String {
        text(sky.condition, temperatureC: sky.temperatureC, aqi: sky.aqi)
    }

    /// Danger comes first, then the air, then hot and cold. A walk is only suggested when none of those apply.
    /// Without a temperature or air quality it goes by the sky alone.
    static func text(_ condition: SkyCondition, temperatureC: Double?, aqi: Int?) -> String {
        switch condition {
        case .fire:
            return String(localized: "Keep well away from the fire and its smoke. Follow local advice.")
        case .flood:
            return String(localized: "Stay out of flood water, on foot and by car. Follow local advice.")
        case .haze, .smokeOrAsh:
            return badAir
        case .heavyRain:
            return String(localized: "Stay in if you can. Outside, wear waterproof clothes and shoes.")
        case .rain:
            if let temperatureC, temperatureC <= coldRain {
                return String(localized: "Take an umbrella and wear warm, waterproof clothes and shoes.")
            }
            return String(localized: "Take an umbrella and wear waterproof shoes.")
        case .clear, .cloudy, .wind, .drySpell:
            break
        }

        if let aqi, aqi > cleanAir { return badAir }
        if let temperatureC {
            if temperatureC >= veryHot {
                return String(localized: "Drink plenty of water, stay in the shade and rest in the hottest hours.")
            }
            if temperatureC <= freezing {
                return String(localized: "Wrap up warm: thick coat, hat, gloves and waterproof shoes.")
            }
        }

        switch condition {
        case .wind: return String(localized: "Wear a windproof jacket and leave the umbrella at home.")
        case .drySpell: return String(localized: "Drink plenty of water and use it with care.")
        default: break
        }
        if let temperatureC, temperatureC <= cool {
            return String(localized: "Good for a walk outside. Wear a warm coat.")
        }
        return condition == .clear
            ? String(localized: "A lovely sky for a walk outside.")
            : String(localized: "Nice for a short walk. Take an umbrella, just in case.")
    }

    private static var badAir: String {
        String(localized: "Better indoors, with the windows shut. Outside, a snug N95 mask helps.")
    }
}
