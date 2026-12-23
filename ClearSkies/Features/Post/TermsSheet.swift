import SwiftUI

// Shown once, the first time someone taps "Post your sky" (and again if the rules change).
// Plain words, short, friendly. The full terms and privacy policy are one tap away.
// TODO (see TODO.md): have the wording checked. The rules themselves are RuleCards, shared with Settings.

struct TermsSheet: View {
    var onAgree: () -> Void
    var onCancel: () -> Void

    @State private var agreed = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        NavigationStack {            // so the terms and the privacy policy can open inside the sheet
            page
                .background(SceneBackground())
                .toolbar(.hidden, for: .navigationBar)
        }
        .tint(Color.csPrimary)
        .presentationDetents([.large])
        .interactiveDismissDisabled(false)
        .sensoryFeedback(.success, trigger: agreed)
    }

    private var page: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: CSSpace.xs) {
                    OrangiView(pose: .hello, mood: .still, height: 96)
                    Text("Before you post")
                        .font(.csTitle).csTightHeading()
                        .foregroundStyle(Color.csInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("Clear Skies is a kind, shared space. A few simple rules keep it that way.")
                        .font(.csBody)
                        .foregroundStyle(Color.csInkMuted)
                        .multilineTextAlignment(.center)

                    RuleCards(compact: true)
                    // With very large text the agreement would fill the screen, so it scrolls with the rules.
                    if textSize.isAccessibilitySize { agreement.padding(.vertical, CSSpace.m) }
                }
                .padding(.horizontal, CSSpace.m)
                .padding(.top, CSSpace.m)
            }
            // With large text it still scrolls: the bar on the side shows for a moment to say so.
            .scrollIndicatorsFlash(onAppear: true)

            // Always in view, so people can read it before they agree.
            if !textSize.isAccessibilitySize { agreement.padding(CSSpace.m) }
        }
    }

    private var agreement: some View {
        let links = textSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: CSSpace.xs)) : AnyLayout(HStackLayout(spacing: CSSpace.l))
        return VStack(spacing: CSSpace.xs) {
            links {
                NavigationLink("Terms of use") { LegalPage.terms }
                NavigationLink("Privacy policy") { LegalPage.privacy }
            }
            .font(.system(.subheadline, design: .rounded, weight: .bold))
            .foregroundStyle(Color.csPrimary)
            .frame(minHeight: 44)

            Toggle(isOn: $agreed) {
                Text("I agree to the terms and will follow these rules.")
                    .font(.csBody)
                    .foregroundStyle(Color.csInk)
            }
            .toggleStyle(.switch)
            .tint(Color.csPrimary)
            .frame(minHeight: 44)

            Button("Agree and continue", action: onAgree)
                .buttonStyle(CSFloatingButtonStyle())
                .disabled(!agreed)

            Button("Not now", action: onCancel)
                .buttonStyle(CSButtonStyle(kind: .text, size: .small))
        }
    }
}

#Preview {
    TermsSheet(onAgree: {}, onCancel: {})
}
