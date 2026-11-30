import SwiftUI

// How the sky looks. The person posting picks one of these six.
// The raw value is exactly what is stored in the database. The ORDER matters: later = hazier,
// and when two conditions tie on the globe the later one wins (see AreaSummary).

enum HazeLevel: String, CaseIterable, Codable, Identifiable {
    case clear, cloudy, rainy, hazy, heavy, red

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .clear: "Clear"
        case .cloudy: "Cloudy"
        case .rainy: "Rainy"
        case .hazy: "Hazy"
        case .heavy: "Heavy haze"
        case .red: "Red sky"
        }
    }

    /// Plain string version, for VoiceOver and tests.
    var spokenName: String {
        switch self {
        case .clear: "Clear"
        case .cloudy: "Cloudy"
        case .rainy: "Rainy"
        case .hazy: "Hazy"
        case .heavy: "Heavy haze"
        case .red: "Red sky"
        }
    }

    /// Pin colour on the globe: Clear is light blue, Cloudy mid blue, Rainy deep blue, Hazy grey, Heavy haze orange, Red sky red.
    var color: Color {
        switch self {
        case .clear: CSPalette.sky400
        case .cloudy: CSPalette.sky600
        case .rainy: CSPalette.sky800
        case .hazy: CSPalette.haze500
        case .heavy: CSPalette.orangi500
        case .red: CSPalette.redSky
        }
    }

    var symbol: String {
        switch self {
        case .clear: "sun.max.fill"
        case .cloudy: "cloud.fill"
        case .rainy: "cloud.rain.fill"
        case .hazy: "cloud.fog.fill"
        case .heavy: "smoke.fill"
        case .red: "sun.haze.fill"
        }
    }
}
