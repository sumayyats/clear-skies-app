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
                : [CSPalette.sky100, Color.csBackground, CSPalette.orangi100]),
            startPoint: .top, endPoint: .bottom)
        .ignoresSafeArea()
    }
}
