import SwiftUI

// A Theme = a painted globe + a backdrop + an accent colour. The rings around photo bubbles never
// change between themes. Textures are made by Tools/make_flat_globe_textures.py.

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
        case .clearDay: "Soft blue and green."
        case .haze: "Grey and orange, through smoke."
        case .night: "Deep and calm."
        case .goldenHour: "A warm sunset glow."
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

    /// The small round globe on the Themes screen (exported from Figma).
    var previewName: String {
        switch self {
        case .clearDay: "ThemeClearDay"
        case .haze: "ThemeHaze"
        case .night: "ThemeNight"
        case .goldenHour: "ThemeGoldenHour"
        }
    }

    /// Night turns the whole app to its dark look (the dark colours are in the colour sets).
    var isDark: Bool { self == .night }

    /// The Post button and the numbers on the photo bubbles (exact colours from the four Figma Homes).
    var accent: Color {
        switch self {
        case .clearDay: Color(csHex: 0xB9541C)
        case .haze: Color(csHex: 0x8E3B12)
        case .night: Color(csHex: 0xF5B942)
        case .goldenHour: Color(csHex: 0xA8431A)
        }
    }

    /// Text on top of the accent colour (kept readable on each).
    var onAccent: Color { self == .night ? Color(csHex: 0x1B1206) : .white }

    /// The ring around a bubble with something new. The same in every theme.
    static let ring = Color(csHex: 0xB9541C)

    /// The small "ClearSkies" title at the top of Home.
    var titleColor: Color { self == .night ? .white : Color(csHex: 0x5C3A24) }

    /// The soft glow around the globe.
    var glow: Color {
        switch self {
        case .clearDay: Color(csHex: 0x5A96F2)
        case .haze: Color(csHex: 0xC9A27E)
        case .night: Color(csHex: 0x3552A8)
        case .goldenHour: Color(csHex: 0xFF9F6E)
        }
    }

    /// The colour the globe darkens to at its edge, so it looks round.
    var edgeShade: Color {
        switch self {
        case .clearDay: Color(csHex: 0x1E4A94)
        case .haze: Color(csHex: 0x6E5C48)
        case .night: Color(csHex: 0x050816)
        case .goldenHour: Color(csHex: 0xB4533A)
        }
    }

    /// Backdrop colours, top to bottom. Clear Day uses the standard soft sky (nil).
    var backdrop: [Color]? {
        switch self {
        case .clearDay: nil
        case .haze: [Color(csHex: 0xE8E0D4), Color(csHex: 0xF5DBBD)]
        case .night: [Color(csHex: 0x080D21), Color(csHex: 0x0F1738)]
        case .goldenHour: [Color(csHex: 0xFFE6CC), Color(csHex: 0xFFC7A8)]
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
