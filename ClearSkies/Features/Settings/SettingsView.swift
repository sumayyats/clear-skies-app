import SwiftUI

// Settings opens as a sheet from the small gear button on the Globe screen.
// Learn and Haze Frame arrive in later steps (shown here as "coming soon"); Themes, Home city and About are ready.

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        NavigationStack {
            List {
                Section {
                    row("Learn", icon: "IconLearn", detail: "Coming soon")
                    row("Haze Frame", icon: "IconHazeFrame", detail: "Coming soon")
                    NavigationLink {
                        ThemesView()
                    } label: {
                        Label { Text("Themes") } icon: { artwork("IconThemes") }
                    }
                    NavigationLink {
                        SavedPlacesView()
                    } label: {
                        Label { Text("Saved places") } icon: {
                            CSIcon(.bookmark, size: 22).foregroundStyle(Color.csPrimary).frame(width: 32, height: 32)
                        }
                    }
                    NavigationLink {
                        HomeCityView()
                    } label: {
                        HStack {
                            Label { Text("Home city") } icon: { artwork("IconHome") }
                            Spacer()
                            // Your city's name, or "Not set".
                            Text(env.homeCity.city?.name ?? String(localized: "Not set"))
                                .font(.csCaption)
                                .foregroundStyle(Color.csInkMuted)
                        }
                    }
                }

                Section {
                    NavigationLink {
                        AboutView()
                    } label: {
                        Label("About Clear Skies", systemImage: "info.circle.fill")
                    }
                }

                #if DEBUG
                Section("Developer") {
                    LabeledContent("Data", value: env.isMockMode ? "Mock (no Config.plist)" : "Supabase")
                    NavigationLink {
                        DesignSystemPreview()
                    } label: {
                        Label("Design system preview", systemImage: "paintbrush.fill")
                    }
                }
                #endif
            }
            .font(.csBody)
            .tint(Color.csPrimary)
            .scrollContentBackground(.hidden)
            .background(Color.csBackground)
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { dismiss() } label: { Image(systemName: "xmark") }
                        .accessibilityLabel("Close")
                }
            }
        }
        .presentationDetents([.large])
    }

    /// One of Mayya's painted icons (in Assets.xcassets), shown at a fixed size.
    private func artwork(_ name: String) -> some View {
        Image(name)
            .resizable()
            .scaledToFit()
            .frame(width: 32, height: 32)
            .accessibilityHidden(true)
    }

    private func row(_ title: LocalizedStringKey, icon: String, detail: LocalizedStringKey) -> some View {
        HStack {
            Label { Text(title) } icon: { artwork(icon) }
            Spacer()
            Text(detail)
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
        }
        .foregroundStyle(Color.csInk)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    SettingsView().environment(AppEnvironment.make())
}
