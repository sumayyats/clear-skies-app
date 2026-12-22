import SwiftUI

// Shown once, the first time someone taps "Post your sky" (and again if the rules change).
// Plain words, short, friendly. The full terms and privacy policy are one tap away.
// TODO (see TODO.md): have the wording checked. The rules themselves are RuleCards, shared with Settings.

struct TermsSheet: View {
    var onAgree: () -> Void
    var onCancel: () -> Void

    @State private var agreed = false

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
                }
                .padding(.horizontal, CSSpace.m)
                .padding(.top, CSSpace.m)
            }
            // With large text it still scrolls: the bar on the side shows for a moment to say so.
            .scrollIndicatorsFlash(onAppear: true)

            VStack(spacing: CSSpace.xs) {
                // Always in view, so people can read them before they agree.
                HStack(spacing: CSSpace.l) {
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
            .padding(CSSpace.m)
        }
    }
}

#Preview {
    TermsSheet(onAgree: {}, onCancel: {})
}
