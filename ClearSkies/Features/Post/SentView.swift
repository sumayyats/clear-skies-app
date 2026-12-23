import SwiftUI

// "Sent for review" (Figma 09): your sealed envelope, with Orangi behind it reacting to the sky you
// picked (Figma "Orangi reacts to the weather", see SkyCondition.orangiPose).
// The envelope is there first, then Orangi pops up from behind it with a small bounce.

struct SentView: View {
    let condition: SkyCondition
    var onDone: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isUp = false          // false: Orangi is still hiding behind the envelope

    var body: some View {
        VStack(spacing: 40) {
            Spacer(minLength: 0)
            ZStack(alignment: .top) {
                // Waving hands when the sky is clear, a gentle sway for every other sky.
                OrangiView(pose: condition.orangiPose, mood: condition == .clear ? .waving : .hopeful, height: 262)
                    .offset(y: isUp ? 0 : 175)
                    // Hides the feet below the envelope while Orangi is down there. The edge is always
                    // behind the envelope, so you never see Orangi cut off. Free space on the other sides.
                    .frame(height: 360, alignment: .top)
                    .mask { Rectangle().padding(.horizontal, -80).padding(.top, -80) }
                EnvelopeBack()
                    .padding(.top, 162)
                    .accessibilityHidden(true)
            }
            // Fades in as one picture. Otherwise you'd see Orangi through the half-faded envelope.
            .compositingGroup()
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
        .onAppear {
            // With Reduce Motion, Orangi is simply there. Otherwise a short wait lets you see the envelope first.
            withAnimation(reduceMotion ? nil : .spring(duration: 0.6, bounce: 0.4).delay(0.45)) { isUp = true }
        }
    }
}
