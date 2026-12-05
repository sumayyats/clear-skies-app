import SwiftUI

// Settings opens as a sheet from the small gear button on the Globe screen.
// Learn, Haze Frame, Themes and Home city arrive in later steps (shown here as "coming soon"); About is ready now.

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
                    row("Home city", icon: "IconHome", detail: "Coming soon")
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
