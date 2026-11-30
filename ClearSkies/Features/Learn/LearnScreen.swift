import SwiftUI

// Placeholder. In step 7 this becomes friendly cards: What to do in haze, Prevent it,
// Watch (videos) and Play (link to the Orangi game).

struct LearnScreen: View {
    var body: some View {
        ComingSoonView(
            title: "Learn",
            message: "What to do in haze, how to prevent it, and a little game with Orangi.",
            pose: .sign)
    }
}

/// Shared "this tab is coming" screen with Orangi.
struct ComingSoonView: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    var pose: OrangiPose = .front

    var body: some View {
        VStack(spacing: CSSpace.m) {
            OrangiView(pose: pose, mood: .hopeful, height: 200)
            Text(title)
                .font(.csHeadline).csTightHeading()
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            Text(message)
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
                .multilineTextAlignment(.center)
            Text("Coming soon")
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
                .padding(.horizontal, CSSpace.m)
                .frame(minHeight: 32)
                .csGlass(in: Capsule())
        }
        .padding(CSSpace.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SceneBackground())
    }
}
