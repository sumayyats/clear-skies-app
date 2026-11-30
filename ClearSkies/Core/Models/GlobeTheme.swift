import SwiftUI

// A Theme = a painted globe + a backdrop + an accent colour. Pin colours (blue, grey, orange,
// red) never change between themes, and every pin has a white edge, so they stay readable.
// Textures are made by Tools/make_theme_textures.swift from the Clear Day texture.

enum GlobeTheme: String, CaseIterable, Identifiable {
    case clearDay, haze, night, goldenHour

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .clearDay: "Clear Day"
        case .haze: "Haze"
        case .night: "Night"
        case .goldenHour: "Golden Hour"
        }
    }

    /// The one-line description shown on the Themes screen.
    var tagline: LocalizedStringKey {
        switch self {
        case .clearDay: "Soft blue and green. The sky as we hope to see it."
        case .haze: "Grey and orange, the globe seen through smoke."
        case .night: "Deep and calm, with the pins glowing softly."
        case .goldenHour: "A warm, playful glow, like the sun going down."
        }
    }

    /// Spoken name for VoiceOver (a plain String, since accessibility labels join text).
    var spokenName: String {
        switch self {
        case .clearDay: "Clear Day"
        case .haze: "Haze"
        case .night: "Night"
        case .goldenHour: "Golden Hour"
        }
    }

    var textureName: String {
        switch self {
        case .clearDay: "GlobeClearDay"
        case .haze: "GlobeHaze"
        case .night: "GlobeNight"
        case .goldenHour: "GlobeGoldenHour"
        }
    }

    /// Night turns the whole app to its dark look (the dark colours are in the colour sets).
    var isDark: Bool { self == .night }

    /// Used for the "new" ring and number on map bubbles, and the glow on new pins.
    var accent: Color {
        switch self {
        case .clearDay: .csPrimary
        case .haze: CSPalette.ember700
        case .night: CSPalette.sun400
        case .goldenHour: CSPalette.orangi700
        }
    }

    /// Text on top of the accent colour (kept readable on each).
    var onAccent: Color { self == .night ? Color.black.opacity(0.85) : .white }

    /// Backdrop colours, top to bottom. Clear Day uses the standard soft sky (nil).
    var backdrop: [Color]? {
        switch self {
        case .clearDay: nil
        case .haze: [Color(red: 0.91, green: 0.88, blue: 0.83), Color(red: 0.96, green: 0.86, blue: 0.74)]
        case .night: [Color(red: 0.03, green: 0.05, blue: 0.13), Color(red: 0.06, green: 0.09, blue: 0.22)]
        case .goldenHour: [Color(red: 1.0, green: 0.90, blue: 0.80), Color(red: 1.0, green: 0.78, blue: 0.66)]
        }
    }
}

// MARK: - Environment: any view can ask "which theme is on?" without needing the whole toolbox

private struct GlobeThemeKey: EnvironmentKey {
    static let defaultValue: GlobeTheme = .clearDay
}

extension EnvironmentValues {
    var globeTheme: GlobeTheme {
        get { self[GlobeThemeKey.self] }
        set { self[GlobeThemeKey.self] = newValue }
    }
}
