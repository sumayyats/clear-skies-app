import SwiftUI

// The app opens straight onto the globe. Learn and Haze Frame are still "coming soon",
// so they live in Settings (the gear button) instead of taking up space as tabs.
// When they're ready, they can become real tabs again (a native TabView) in one small change.

struct RootView: View {
    var body: some View {
        GlobeScreen()
    }
}

#Preview {
    RootView().environment(AppEnvironment.make())
}
