import SwiftUI

// The app's entry point. `@main` tells iOS "start here".
// We build the shared toolbox (AppEnvironment) once and hand it to every screen.

@main
struct ClearSkiesApp: App {
    @State private var environment = AppEnvironment.make()

    init() {
        LetterFont.register()      // the typewriter font used in letters
    }

    var body: some Scene {
        WindowGroup {
            ThemedRoot().environment(environment)
        }
    }
}

/// Decides the look of the whole app: your chosen theme, or (by default) whatever the phone is set to.
private struct ThemedRoot: View {
    @Environment(AppEnvironment.self) private var env
    // In automatic mode we never force a colour scheme, so this is the phone's real setting.
    @Environment(\.colorScheme) private var systemScheme

    var body: some View {
        let theme = env.themes.resolved(systemIsDark: systemScheme == .dark)
        RootView()
            .environment(\.globeTheme, theme)
            // Automatic: no override (the app follows the phone). Picked a theme: its own light/dark look.
            .preferredColorScheme(env.themes.isAutomatic ? nil : (theme.isDark ? .dark : .light))
    }
}
