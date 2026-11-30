import SwiftUI

// After sending: Orangi says thank you, explains that posts are checked first, and offers
// to share the app.

struct ThankYouView: View {
    var haze: HazeLevel = .clear
    var onDone: () -> Void

    /// A blue sky makes Orangi wave hands up and down. Any haze makes Orangi sad.
    private var isClear: Bool { haze == .clear }

    var body: some View {
        VStack(spacing: CSSpace.l) {
            Spacer()

            ZStack {
                if isClear {
                    FloatingDecor(systemImage: "heart.fill", size: 18, color: CSPalette.orangi400).offset(x: -110, y: -90)
                    FloatingDecor(systemImage: "heart.fill", size: 14, color: CSPalette.ember500, delay: 0.5).offset(x: 115, y: -60)
                    FloatingDecor(systemImage: "sparkle", size: 20, color: CSPalette.sun400, delay: 0.9).offset(x: 100, y: 70)
                } else {
                    FloatingDecor(systemImage: "cloud.fill", size: 26, color: CSPalette.haze300).offset(x: -110, y: -80)
                    FloatingDecor(systemImage: "cloud.fill", size: 18, color: CSPalette.haze300, delay: 0.7).offset(x: 110, y: -50)
                }
                if isClear {
                    OrangiView(pose: .front, mood: .waving, height: 210)
                } else {
                    OrangiView(pose: .sad, mood: .hopeful, height: 210)
                }
            }

            Image(systemName: "checkmark")
                .font(.system(size: 26, weight: .black))
                .foregroundStyle(Color.csAccentForeground)
                .frame(width: 56, height: 56)
                .background(Color.csAccent, in: Circle())
                .accessibilityHidden(true)

            VStack(spacing: CSSpace.xs) {
                Text(isClear ? "Thank you!" : "Thank you for sharing")
                    .font(.csHeadline).csTightHeading()
                    .foregroundStyle(Color.csInk)
                    .accessibilityAddTraits(.isHeader)
                Text(isClear
                     ? "Your sky will appear on the globe once it has been checked."
                     : "Stay safe in the haze. Your sky will appear on the globe once it has been checked.")
                    .font(.csBody)
                    .foregroundStyle(Color.csInkMuted)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, CSSpace.l)

            Spacer()

            VStack(spacing: CSSpace.s) {
                ShareLink(item: AppConfig.shareURL,
                          message: Text("I shared the sky where I am on Clear Skies.")) {
                    Label("Share Clear Skies", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(CSButtonStyle(kind: .secondary, fullWidth: true))

                Button("Done", action: onDone)
                    .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.bottom, CSSpace.m)
        }
    }
}
