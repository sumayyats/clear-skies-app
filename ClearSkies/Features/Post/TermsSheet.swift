import SwiftUI

// Shown once, the first time someone taps "Post your sky" (and again if the rules change).
// Plain words, short, friendly. The full terms and privacy policy are one tap away.
// TODO (see TODO.md): have the wording checked and add the real Terms and Privacy URLs.

struct TermsSheet: View {
    var onAgree: () -> Void
    var onCancel: () -> Void

    @State private var agreed = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: CSSpace.m) {
                    OrangiView(pose: .hello, mood: .still, height: 150)
                    Text("Before you post")
                        .font(.csHeadline).csTightHeading()
                        .foregroundStyle(Color.csInk)
                        .accessibilityAddTraits(.isHeader)
                    Text("Clear Skies is a kind, shared space. A few simple rules keep it that way.")
                        .font(.csBody)
                        .foregroundStyle(Color.csInkMuted)
                        .multilineTextAlignment(.center)

                    VStack(alignment: .leading, spacing: CSSpace.s) {
                        rule("camera.fill", "Skies only", "Post a photo of the sky. No faces, no personal information.")
                        rule("mappin.and.ellipse", "City level only", "We only keep the city you pick, never your exact location.")
                        rule("checkmark.shield.fill", "Checked first", "Every post is looked at before it appears on the globe.")
                        rule("flag.fill", "Report and block", "You can report any post, or block a person, from the \"...\" menu.")
                    }
                    .padding(CSSpace.m)
                    .background(Color.csSurface, in: RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous))

                    HStack(spacing: CSSpace.m) {
                        Link("Terms of use", destination: AppConfig.termsURL)
                        Link("Privacy policy", destination: AppConfig.privacyPolicyURL)
                    }
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.csPrimary)
                }
                .padding(.horizontal, CSSpace.m)
                .padding(.top, CSSpace.xl)
            }

            VStack(spacing: CSSpace.s) {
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
        .background(SceneBackground())
        .tint(Color.csPrimary)
        .presentationDetents([.large])
        .interactiveDismissDisabled(false)
        .sensoryFeedback(.success, trigger: agreed)
    }

    private func rule(_ icon: String, _ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        HStack(alignment: .top, spacing: CSSpace.s) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color.csPrimary)
                .frame(width: 28)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(.body, design: .rounded, weight: .bold)).foregroundStyle(Color.csInk)
                Text(text).font(.csCaption).foregroundStyle(Color.csInkMuted)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    TermsSheet(onAgree: {}, onCancel: {})
}
