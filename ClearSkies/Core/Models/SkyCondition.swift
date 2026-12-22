import SwiftUI

// How the sky looks. The person posting picks the closest one of these ten (Figma screen 07).
// The raw value (the word in quotes) is exactly what is stored in the database, so never change it
// without a new migration. The order here is the order on the "How's your sky?" screen.

enum SkyCondition: String, CaseIterable, Codable, Identifiable {
    case clear, cloudy, rain
    case heavyRain = "heavy_rain"
    case wind, flood, haze
    case smokeOrAsh = "smoke_or_ash"
    case fire
    case drySpell = "dry_spell"

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .clear: "Clear"
        case .cloudy: "Cloudy"
        case .rain: "Rain"
        case .heavyRain: "Heavy rain"
        case .wind: "Wind"
        case .flood: "Flood"
        case .haze: "Haze"
        case .smokeOrAsh: "Smoke or ash"
        case .fire: "Fire"
        case .drySpell: "Dry spell"
        }
    }

    /// Plain string version, for VoiceOver and tests.
    var spokenName: String {
        switch self {
        case .clear: String(localized: "Clear")
        case .cloudy: String(localized: "Cloudy")
        case .rain: String(localized: "Rain")
        case .heavyRain: String(localized: "Heavy rain")
        case .wind: String(localized: "Wind")
        case .flood: String(localized: "Flood")
        case .haze: String(localized: "Haze")
        case .smokeOrAsh: String(localized: "Smoke or ash")
        case .fire: String(localized: "Fire")
        case .drySpell: String(localized: "Dry spell")
        }
    }

    /// The painted icon in Assets.xcassets, copied as-is from the Figma icon library.
    var iconName: String {
        switch self {
        case .clear: "SkyClear"
        case .cloudy: "SkyCloudy"
        case .rain: "SkyRain"
        case .heavyRain: "SkyHeavyRain"
        case .wind: "SkyWind"
        case .flood: "SkyFlood"
        case .haze: "IconHazeFrame"      // Figma uses the haze frame icon for Haze
        case .smokeOrAsh: "SkySmoke"
        case .fire: "SkyFire"
        case .drySpell: "SkyDrySpell"
        }
    }

    /// Dot and pin colour. The same in every theme.
    var color: Color {
        switch self {
        case .clear: CSPalette.sky400
        case .cloudy, .wind: CSPalette.sky600
        case .rain, .heavyRain, .flood: CSPalette.sky800
        case .haze: CSPalette.haze500
        case .smokeOrAsh: CSPalette.haze700
        case .fire: CSPalette.redSky
        case .drySpell: CSPalette.sun400
        }
    }

    /// How Orangi reacts to this sky (Figma "Orangi reacts to the weather").
    var orangiPose: OrangiPose {
        switch self {
        case .clear: .hello
        case .cloudy: .front
        case .rain: .plant
        case .wind: .side
        case .heavyRain, .flood, .drySpell: .sad
        case .haze, .smokeOrAsh, .fire: .mask
        }
    }
}

/// A painted sky icon at a fixed size. Decoration only: put the name in text next to it.
struct ConditionIcon: View {
    let condition: SkyCondition
    var size: CGFloat = 44

    var body: some View {
        Image(condition.iconName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}
