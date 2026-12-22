import SwiftUI

// Community rules (Figma 15). The same four rules are shown before someone's first post (TermsSheet).

struct CommunityRulesView: View {
    var body: some View {
        CardPage(title: "Community rules") {
            Text("Clear Skies is a kind, shared space. A few simple rules keep it that way.")
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
            RuleCards()
            LegalLinks()
        }
    }
}

struct RuleCards: View {
    var body: some View {
        VStack(spacing: CSSpace.s) {
            rule("SkyRain", "Skies only", "Post a photo of the sky. No faces, no personal information.")
            rule("IconHome", "City level only", "We only keep the city you pick, never your exact location.")
            rule("IconSatellite", "Checked first", "Every post is looked at before it appears on the globe.")
            rule("IconJustice", "Report and block", "You can report any post, or block a person, from the \"...\" menu.")
        }
    }

    private func rule(_ icon: String, _ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        CardRow(picture: .icon(icon), title: Text(title), detail: Text(text), ending: .none)
    }
}

/// Terms of use and Privacy policy, as two cards.
struct LegalLinks: View {
    var body: some View {
        NavigationLink { LegalPage.terms } label: { CardRow(title: Text("Terms of use")) }
            .buttonStyle(PressableStyle())
        NavigationLink { LegalPage.privacy } label: { CardRow(title: Text("Privacy policy")) }
            .buttonStyle(PressableStyle())
    }
}
