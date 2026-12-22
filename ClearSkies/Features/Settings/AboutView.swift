import SwiftUI

// About: the project, Orangi, credits and licences, how to contact us, and a plain-language
// summary of what data the app collects. Links come from AppConfig (placeholders for now).

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.xl) {
                header

                card("The project") {
                    Text("Clear Skies is a small awareness app about forest fires and haze, wherever they happen. People post a picture of the sky where they are, and everyone can see those skies on the globe. It began with Orangi the orangutan and the forests of Indonesia, and it is for everyone, anywhere.")
                }

                card("Your data and privacy") {
                    VStack(alignment: .leading, spacing: CSSpace.xs) {
                        Text("When you post a sky, we collect the photo and the city you choose. They are checked first, then shown to others on the globe.")
                        Text("We never ask for your exact location and never store an address. There are no ads, no tracking and no analytics.")
                        Text("Photos you use in Frame stay on your phone.")
                    }
                }

                card("Credits") {
                    VStack(alignment: .leading, spacing: CSSpace.xs) {
                        credit("Clear Skies", "Built by Mayya.")
                        credit("Orangi", "Artwork by Lulu.")
                        // Hidden for now at Mayya's request. Restore when ready:
                        // credit("Haze Frame", "Inspired by an idea from Anies Baswedan.")
                        credit("Country flags", "circle-flags, MIT licence.")
                        credit("Letter font", "Special Elite by Astigmatic, Apache License 2.0.")
                        credit("Weather", "Open-Meteo.com, CC BY 4.0.")
                        credit("Air quality", "CAMS (Copernicus Atmosphere Monitoring Service), through Open-Meteo.com.")
                        credit("Land shapes", "Natural Earth, public domain.")
                        credit("City names", "GeoNames, CC BY 4.0.")
                    }
                }

                card("Contact and legal") {
                    VStack(alignment: .leading, spacing: CSSpace.s) {
                        Link(destination: URL(string: "mailto:\(AppConfig.supportEmail)")!) {
                            Label("Report a problem or say hello", systemImage: "envelope.fill")
                        }
                        Link(destination: AppConfig.privacyPolicyURL) {
                            Label("Privacy policy", systemImage: "hand.raised.fill")
                        }
                        Link(destination: AppConfig.termsURL) {
                            Label("Terms of use", systemImage: "doc.text.fill")
                        }
                    }
                    .font(.system(.body, design: .rounded, weight: .semibold))
                    .foregroundStyle(Color.csSecondary)
                }
            }
            .padding(CSSpace.m)
        }
        .background(SceneBackground())
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var header: some View {
        VStack(spacing: CSSpace.xs) {
            OrangiView(pose: .hello, mood: .happy, height: 170)
            Text("Clear Skies")
                .font(.csHeadline).csTightHeading()
                .foregroundStyle(Color.csInk)
            Text("Version \(Self.versionString)")
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
        }
        .frame(maxWidth: .infinity)
    }

    private func card<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: CSSpace.s) {
            Text(title)
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            content()
                .font(.csBody)
                .foregroundStyle(Color.csInk)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .csCard()
    }

    private func credit(_ name: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).font(.system(.body, design: .rounded, weight: .bold))
            Text(text).foregroundStyle(Color.csInkMuted)
        }
        .accessibilityElement(children: .combine)
    }

    static var versionString: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}

#Preview {
    NavigationStack { AboutView() }
}
