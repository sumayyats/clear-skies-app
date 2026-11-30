import SwiftUI

// Orangi, the mascot. Artwork by Lulu, taken from the Figma "Orangi character" page
// (Poses sheet) and used exactly as drawn: never redrawn, recoloured or cropped.
// Feelings come from ANIMATION only (sway, bounce, cough shake, hands up and down).
//
// Usage:  OrangiView(pose: .front, mood: .waving, height: 240)
//
// `height` is how tall the standing FRONT pose is. Every other pose is scaled by the same
// amount, so Orangi never changes size when you switch pose.

enum OrangiPose {
    case front, side, back          // main poses
    case hello                      // both hands up, happy
    case sad                        // teary, for the haze moments
    case plant                      // holding a seedling
    case sign                       // holding the "Clear Skies" sign
    case wave                       // one hand waving
    case mask                       // wearing a mask

    var assetName: String {
        switch self {
        case .front: "OrangiFront"
        case .side: "OrangiSide"
        case .back: "OrangiBack"
        case .hello: "OrangiHello"
        case .sad: "OrangiSad"
        case .plant: "OrangiPlant"
        case .sign: "OrangiSign"
        case .wave: "OrangiWave"
        case .mask: "OrangiMask"
        }
    }

    /// Size of the image file in pixels. The Front pose is 1200 px tall; every pose uses the
    /// same pixel scale, which keeps them the right size next to each other.
    var pixelSize: CGSize {
        switch self {
        case .front: CGSize(width: 642, height: 1200)
        case .side: CGSize(width: 577, height: 1196)
        case .back: CGSize(width: 641, height: 1198)
        case .hello: CGSize(width: 975, height: 1201)
        case .sad: CGSize(width: 627, height: 1177)
        case .plant: CGSize(width: 628, height: 1180)
        case .sign: CGSize(width: 630, height: 1182)
        case .wave: CGSize(width: 837, height: 1236)
        case .mask: CGSize(width: 663, height: 1245)
        }
    }
}

enum OrangiMood {
    case still        // no movement
    case hopeful      // gentle sway
    case happy        // squash-and-stretch bounce
    case coughing     // small shake + greyer tint
    case celebrating  // big jumps
    case waving       // hands go up and down (switches between Front and Hello poses)
}

struct OrangiView: View {
    var pose: OrangiPose = .front
    var mood: OrangiMood = .still
    var height: CGFloat = 200   // height of the standing front pose, in points

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Flips between two values forever; the numbers below read it to move Orangi.
    @State private var flip = false

    private var scale: CGFloat { height / 1200 }

    var body: some View {
        Group {
            if mood == .waving {
                waving
            } else {
                standard
            }
        }
        .accessibilityElement()
        .accessibilityLabel(mood == .waving ? "Orangi the orangutan, waving" : "Orangi the orangutan")
    }

    // MARK: Hands up and down
    // A two-frame flip: hands down (Front), hands up (Hello). Each switch gets a tiny hop.
    // With Reduce Motion on, Orangi simply shows the happy hands-up pose and stays still.
    private var waving: some View {
        TimelineView(.periodic(from: .now, by: 0.6)) { context in
            let up = reduceMotion || Int(context.date.timeIntervalSinceReferenceDate / 0.6) % 2 == 0
            ZStack(alignment: .bottom) {
                // The picture swaps instantly (no cross-fade, which would ghost both poses).
                picture(up ? .hello : .front)
                    .animation(nil, value: up)
            }
            .frame(width: OrangiPose.hello.pixelSize.width * scale,
                   height: OrangiPose.wave.pixelSize.height * scale,
                   alignment: .bottom)
            .offset(y: (up && !reduceMotion) ? -8 * (height / 240) : 0)
            .animation(reduceMotion ? nil : .spring(duration: 0.35, bounce: 0.45), value: up)
        }
    }

    // MARK: Every other mood
    private var standard: some View {
        picture(pose)
            // Coughing: a little greyer, as if smoke is around.
            .saturation(mood == .coughing ? 0.45 : 1)
            .brightness(mood == .coughing ? -0.04 : 0)
            .rotationEffect(.degrees(rotation), anchor: .bottom)
            .scaleEffect(x: scaleX, y: scaleY, anchor: .bottom)
            .offset(x: shakeX, y: jumpY)
            .animation(animation, value: flip)
            .onAppear { if !reduceMotion && mood != .still { flip = true } }
    }

    private func picture(_ pose: OrangiPose) -> some View {
        Image(pose.assetName)
            .resizable()
            .scaledToFit()
            .frame(width: pose.pixelSize.width * scale, height: pose.pixelSize.height * scale)
    }

    private var rotation: Double {
        guard !reduceMotion else { return 0 }
        switch mood {
        case .hopeful: return flip ? 3 : -3
        case .celebrating: return flip ? 5 : -5
        default: return 0
        }
    }

    private var scaleX: CGFloat { (!reduceMotion && flip && mood == .happy) ? 1.04 : 1 }
    private var scaleY: CGFloat { (!reduceMotion && flip && mood == .happy) ? 0.96 : 1 }

    private var jumpY: CGFloat {
        guard !reduceMotion, flip else { return 0 }
        switch mood {
        case .happy: return -14
        case .celebrating: return -28
        default: return 0
        }
    }

    private var shakeX: CGFloat { (!reduceMotion && flip && mood == .coughing) ? 3 : 0 }

    private var animation: Animation? {
        guard !reduceMotion else { return nil }
        switch mood {
        case .still, .waving: return nil
        case .hopeful: return .easeInOut(duration: 2).repeatForever(autoreverses: true)
        case .happy: return .easeOut(duration: 0.45).repeatForever(autoreverses: true)
        case .coughing: return .linear(duration: 0.07).repeatForever(autoreverses: true)
        case .celebrating: return .easeOut(duration: 0.4).repeatForever(autoreverses: true)
        }
    }
}

#Preview {
    HStack {
        OrangiView(pose: .front, mood: .waving, height: 200)
        OrangiView(pose: .sad, mood: .coughing, height: 200)
    }
    .padding()
    .background(Color.csBackground)
}
