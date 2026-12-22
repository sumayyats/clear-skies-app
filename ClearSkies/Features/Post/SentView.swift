import SwiftUI

// "Sent for review" (Figma 09): your sealed envelope, with Orangi behind it reacting to the sky you
// picked (Figma "Orangi reacts to the weather", see SkyCondition.orangiPose).

struct SentView: View {
    let condition: SkyCondition
    var onDone: () -> Void

    var body: some View {
        VStack(spacing: 40) {
            Spacer(minLength: 0)
            ZStack(alignment: .top) {
                // Waving hands when the sky is clear, a gentle sway for every other sky.
                OrangiView(pose: condition.orangiPose, mood: condition == .clear ? .waving : .hopeful, height: 262)
                EnvelopeBack()
                    .padding(.top, 162)
                    .accessibilityHidden(true)
            }
            VStack(spacing: 10) {
                Text("Sent for review")
                    .font(.csTitle).csTightHeading()
                    .foregroundStyle(Color.csInk)
                    .accessibilityAddTraits(.isHeader)
                Text("Your sky appears on the globe once it has been checked.")
                    .font(.csBody)
                    .foregroundStyle(Color.csInkMuted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 300)
            }
            Spacer(minLength: 0)
            SheetRoundButton(icon: .close, label: "Close", diameter: 54, action: onDone)
                .padding(.bottom, CSSpace.xxl)
        }
        .padding(.horizontal, CSSpace.m)
    }
}
