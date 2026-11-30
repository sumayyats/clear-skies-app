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
                    row("Learn", systemImage: "book.fill", detail: "Coming soon")
                    row("Haze Frame", systemImage: "photo.on.rectangle.angled", detail: "Coming soon")
                    NavigationLink {
                        ThemesView()
                    } label: {
                        Label("Themes", systemImage: "paintpalette.fill")
                    }
                    row("Home city", systemImage: "house.fill", detail: "Coming soon")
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

    private func row(_ title: LocalizedStringKey, systemImage: String, detail: LocalizedStringKey) -> some View {
        HStack {
            Label(title, systemImage: systemImage)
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
