import SwiftUI

// The soft full-screen backdrop behind the globe: pale sky at the top fading to warm peach.
// In dark mode it becomes a deep night blue. Themes swap it for their own colours.

struct SceneBackground: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.globeTheme) private var theme

    var body: some View {
        LinearGradient(
            colors: theme.backdrop ?? (scheme == .dark
                ? [CSPalette.sky800.opacity(0.8), Color.csBackground]
                : [Color(csHex: 0xDCEBF6), .white, Color(csHex: 0xFBE3CA)]),
            startPoint: .top, endPoint: .bottom)
        .ignoresSafeArea()
    }
}

extension View {
    /// Light or dark to match the theme, right away. iOS doesn't always tell a page that is already open
    /// (Settings, behind Themes) that the app went from dark to light, so its cards could stay dark.
    func followsTheme() -> some View { modifier(FollowsTheme()) }
}

private struct FollowsTheme: ViewModifier {
    @Environment(\.globeTheme) private var theme

    func body(content: Content) -> some View {
        content.environment(\.colorScheme, theme.isDark ? .dark : .light)
    }
}
