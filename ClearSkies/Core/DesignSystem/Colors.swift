import SwiftUI

// Brand colours, read from the Figma "Brand system" page.
//
// Every colour lives in Assets.xcassets as a "colour set". A colour set can hold a
// light value AND a dark value, so iOS picks the right one automatically.
// The asset names match the Figma variable names: "semantic/primary" -> "SemanticPrimary".
//
// Light values come straight from Figma. Dark values are PROPOSED (Figma has none yet),
// so please review them in the preview screen.
//
// Use these names in views, e.g. `.foregroundStyle(.csInk)` or `.background(.csSurface)`.

extension Color {
    // MARK: Semantic colours: what a colour is FOR (these adapt to dark mode)
    static let csBackground = Color("SemanticBackground")
    static let csSurface = Color("SemanticSurface")          // cards, tags
    static let csBorder = Color("SemanticBorder")
    /// The thin outline on floating bars and round buttons: crisp white by day, a soft see-through
    /// glassy edge at night (pure white would glare on a dark screen).
    static let csRim = Color(UIColor { traits in
        traits.userInterfaceStyle == .dark ? UIColor.white.withAlphaComponent(0.22) : UIColor.white
    })
    static let csInk = Color("SemanticInk")                  // main text
    static let csInkMuted = Color("SemanticInkMuted")        // secondary text

    static let csPrimary = Color("SemanticPrimary")          // buttons and key actions
    static let csPrimaryHover = Color("SemanticPrimaryHover")
    static let csPrimaryPressed = Color("SemanticPrimaryPressed")
    static let csPrimaryForeground = Color("SemanticPrimaryForeground")

    static let csSecondary = Color("SemanticSecondary")      // links (sky blue)
    static let csSecondaryFill = Color("SemanticSecondaryFill")        // peach button
    static let csSecondaryPressed = Color("SemanticSecondaryPressed")
    static let csOnSecondaryFill = Color("SemanticOnSecondaryFill")

    static let csAccent = Color("SemanticAccent")            // leaf green: good news
    static let csAccentForeground = Color("SemanticAccentForeground")
    static let csAlert = Color("SemanticAlert")              // ember: warnings
    static let csAlertForeground = Color("SemanticAlertForeground")
    static let csAlertFill = Color("SemanticAlertFill")      // soft banner background

    static let csDisabledBackground = Color("SemanticDisabledBg")
    static let csDisabledText = Color("SemanticDisabledText")
}

// MARK: Palette: the tint ramps, the same in light and dark mode.
// Used for illustration, backgrounds and chips.
enum CSPalette {
    static let orangi100 = Color("PaletteOrangi100")   // Peach
    static let orangi200 = Color("PaletteOrangi200")   // Face
    static let orangi400 = Color("PaletteOrangi400")   // Glow
    static let orangi500 = Color("PaletteOrangi500")   // Orangi orange
    static let orangi700 = Color("PaletteOrangi700")   // Bark

    static let sky100 = Color("PaletteSky100")
    static let sky400 = Color("PaletteSky400")
    static let sky600 = Color("PaletteSky600")
    static let sky800 = Color("PaletteSky800")

    static let leaf100 = Color("PaletteLeaf100")
    static let leaf500 = Color("PaletteLeaf500")
    static let leaf700 = Color("PaletteLeaf700")
    static let sun400 = Color("PaletteSun400")

    static let haze100 = Color("PaletteHaze100")
    static let haze300 = Color("PaletteHaze300")
    static let haze500 = Color("PaletteHaze500")
    static let haze700 = Color("PaletteHaze700")

    static let ember100 = Color("PaletteEmber100")
    static let ember500 = Color("PaletteEmber500")
    static let ember700 = Color("PaletteEmber700")

    // Red sky pin colour. Not in the Figma palette yet: PROPOSED by Claude, please confirm or replace.
    static let redSky = Color("PaletteRedSky")

    static let chipModerateBackground = Color("ChipModerateBg")
    static let chipModerateText = Color("ChipModerateText")
}
