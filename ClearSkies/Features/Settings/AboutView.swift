import SwiftUI

// About (Figma 17): the project, Orangi, the credits, and the way to the privacy policy, terms and contact.

struct AboutView: View {
    var body: some View {
        CardPage(title: "About") {
            header
            CardText(title: "The project",
                     text: "A small awareness app about forest fires and haze, wherever they happen. People post the sky where they are, and everyone can see it.")
            // Hidden for now at Mayya's request. Add when ready: "Haze Frame: inspired by an idea from Anies Baswedan"
            CardText(title: "Credits",
                     text: "Built by Mayya · Orangi artwork by Lulu · Flags: circle-flags (MIT) · Letter font: Special Elite by Astigmatic (Apache 2.0) · Weather: Open-Meteo.com (CC BY 4.0) · Air quality: CAMS (Copernicus Atmosphere Monitoring Service), through Open-Meteo.com · Land: Natural Earth · Cities: GeoNames (CC BY 4.0)")
            LegalLinks(privacyFirst: true)
            NavigationLink { ContactView() } label: { CardRow(title: Text("Contact us")) }
                .buttonStyle(PressableStyle())
        }
    }

    private var header: some View {
        VStack(spacing: CSSpace.xs) {
            OrangiView(pose: .hello, mood: .happy, height: 150)
            Text("Clear Skies")
                .font(.csTitle).csTightHeading()
                .foregroundStyle(Color.csInk)
            Text("Version \(Self.versionString)")
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, CSSpace.m)
    }

    static var versionString: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }
}

#Preview {
    NavigationStack { AboutView() }
}
