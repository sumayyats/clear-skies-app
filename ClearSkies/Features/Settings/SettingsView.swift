import SwiftUI

// Settings (Figma 11). It opens as a sheet from the gear button on Home.
// Learn and Haze Frame are hidden until they are ready.

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppEnvironment.self) private var env
    @Environment(\.globeTheme) private var theme

    var body: some View {
        NavigationStack {
            SheetPage(title: "Settings", onClose: { dismiss() }) {
                VStack(spacing: CSSpace.s) {
                    link("IconThemes", "Themes", themeName) { ThemesView() }
                    link("IconHome", "Saved places", savedNames) { SavedPlacesView() }
                    link("IconHome", "Home city", homeName) { HomeCityView() }
                    link("IconLearn", "Community rules", Text("City only, photos reviewed")) { CommunityRulesView() }
                    link("IconAlert", "Report or block", Text("Keep skies friendly")) { ReportOrBlockView() }
                    link("IconTree", "About", nil) { AboutView() }
                }
                Text("Clear Skies is not an official alert or forecasting service.")
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                #if DEBUG
                developer
                #endif
            }
        }
        .tint(Color.csPrimary)
        .presentationDetents([.large])
        // An open sheet doesn't follow the app when you pick a theme, so it is told here too.
        .preferredColorScheme(env.themes.isAutomatic ? nil : (theme.isDark ? .dark : .light))
    }

    private func link<Page: View>(_ icon: String, _ title: LocalizedStringKey, _ detail: Text?,
                                  @ViewBuilder page: @escaping () -> Page) -> some View {
        NavigationLink(destination: page) {
            CardRow(picture: .icon(icon), title: Text(title), detail: detail)
        }
        .buttonStyle(PressableStyle())
    }

    private var themeName: Text {
        env.themes.choice.map { Text($0.title) } ?? Text("Match my phone")
    }

    /// "London, Kuching"
    private var savedNames: Text {
        env.saved.cities.isEmpty ? Text("None yet")
            : Text(verbatim: env.saved.cities.map { $0.name }.formatted(.list(type: .and, width: .narrow)))
    }

    private var homeName: Text {
        env.homeCity.city.map { Text(verbatim: $0.name) } ?? Text("Not set")
    }

    #if DEBUG
    /// Only in builds from Xcode. People who download the app never see it.
    private var developer: some View {
        VStack(alignment: .leading, spacing: CSSpace.s) {
            Text(verbatim: "Developer: \(env.isMockMode ? "sample data (no Config.plist)" : "Supabase")")
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
            NavigationLink { DesignSystemPreview().toolbar(.visible, for: .navigationBar) } label: {
                CardRow(title: Text(verbatim: "Design system preview"))
            }
            .buttonStyle(PressableStyle())
        }
    }
    #endif
}

#Preview {
    SettingsView().environment(AppEnvironment.make())
}
