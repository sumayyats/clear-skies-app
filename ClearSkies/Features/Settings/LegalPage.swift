import SwiftUI

// Privacy policy and Terms of use (Figma 17b and 17c).
// NOT FINAL: these are short summaries with a visible placeholder line. The full texts still have to be
// written and checked (see TODO.md).

struct LegalPage: View {
    let title: LocalizedStringKey
    let sections: [CardText]
    let placeholder: LocalizedStringKey

    var body: some View {
        CardPage(title: title) {
            ForEach(sections.indices, id: \.self) { sections[$0] }
            Text(placeholder)
                .font(.csCaption)
                .foregroundStyle(Color.csPrimary)
        }
    }

    static var privacy: LegalPage {
        LegalPage(title: "Privacy policy", sections: [
            CardText(title: "What we collect",
                     text: "When you post a sky, we collect the photo and the city you choose. They are checked first, then shown to others."),
            CardText(title: "What we never do",
                     text: "We never ask for your exact location and never store an address. No ads, no tracking, no analytics."),
        ], placeholder: "PLACEHOLDER: full privacy policy text to be written and checked.")
    }

    static var terms: LegalPage {
        LegalPage(title: "Terms of use", sections: [
            CardText(title: "Your posts",
                     text: "Post only your own photos of the sky. Follow the community rules."),
            CardText(title: "Not a warning service",
                     text: "Clear Skies is not an official alert or forecasting service."),
        ], placeholder: "PLACEHOLDER: full terms of use to be written and checked.")
    }
}
