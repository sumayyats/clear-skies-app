import SwiftUI

// The paper things a letter is made of, copied from Figma: the sheet, the envelope (front and back),
// the wax seal, the stamp and the polaroid. Paper looks the same in light and dark mode, like real paper.

enum PaperInk {
    static let letter = Color(csHex: 0x4A2512)       // the typewriter ink
    static let muted = Color(csHex: 0x5C3A24)        // small print on paper
    static let polaroid = Color(csHex: 0x5F5545)     // the words under a polaroid
    static let rule = Color(csHex: 0xC9B492)         // the thin lines
}

/// A sheet of letter paper. Use it as a background: it fills whatever is in front of it.
struct PaperSheet: View {
    var corner: CGFloat = 8

    var body: some View {
        Color.clear
            .overlay { Image(decorative: "LetterPaper").resizable().scaledToFill() }
            .clipShape(RoundedRectangle(cornerRadius: corner, style: .continuous))
            .shadow(color: Color(csHex: 0x9D9D9D).opacity(0.3), radius: 15, y: 14)
    }
}

/// The front: country flag, stamp (their photo) and where it comes from.
struct EnvelopeFront: View {
    let sky: Sky
    var photoURL: URL?

    var body: some View {
        Image(decorative: "EnvelopeFront")
            .resizable()
            .overlay(alignment: .topLeading) {
                CountryFlag(code: sky.countryCode, size: 33).padding(.leading, 16).padding(.top, 13)
            }
            .overlay(alignment: .topTrailing) {
                PhotoStamp { SkyThumb(sky: sky, url: photoURL, symbolSize: 34) }
                    .frame(width: 64, height: 80)
                    .padding(.top, 21).padding(.trailing, 23)
            }
            .overlay(alignment: .bottomLeading) {
                Text("Letter from \(sky.city)")
                    .font(.csLetterSmall)
                    .foregroundStyle(PaperInk.muted)
                    .lineLimit(1).minimumScaleFactor(0.6)
                    .padding(.leading, 26).padding(.bottom, 20).padding(.trailing, 26)
            }
            .envelopeShape()
    }
}

/// The back: the flap, closed with the wax seal.
struct EnvelopeBack: View {
    var body: some View {
        Image(decorative: "EnvelopeBack")
            .resizable()
            .envelopeShape()
            .overlay {
                Image(decorative: "WaxSeal")
                    .resizable()
                    .frame(width: 92, height: 92)
                    .shadow(color: Color(csHex: 0x330D0D).opacity(0.35), radius: 4, y: 4)
                    .offset(y: 12)
            }
    }
}

private extension View {
    /// 330 × 220 with rounded corners, as in Figma. The words on it stay a sensible size, like print.
    func envelopeShape() -> some View {
        self
            .frame(width: 330, height: 220)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .shadow(color: Color(csHex: 0x2B1A10).opacity(0.15), radius: 2, y: 2)
            .shadow(color: Color(csHex: 0x9D9D9D).opacity(0.28), radius: 20, y: 22)
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }
}

/// A postage stamp with a picture in it.
struct PhotoStamp<Picture: View>: View {
    @ViewBuilder var picture: Picture

    var body: some View {
        GeometryReader { geo in
            Image(decorative: "StampPaper")
                .resizable()
                .overlay {
                    picture
                        .frame(width: geo.size.width * 0.86, height: geo.size.height * 0.89)
                        .clipped()
                        .border(Color(csHex: 0x8A2F1C), width: 1)
                }
        }
        .shadow(color: Color(csHex: 0x2B1A0F).opacity(0.25), radius: 2.5, y: 2)
    }
}

/// A photo with a thick white border and a line of writing under it.
struct PolaroidFrame<Picture: View>: View {
    var border: CGFloat = 12
    /// The picture's width divided by its height.
    var ratio: CGFloat = 196 / 212
    /// How tall the white strip under the picture is.
    var strip: CGFloat = 50
    var corner: CGFloat = 6
    let caption: Text
    @ViewBuilder var picture: Picture

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Color(csHex: 0xE9E4DC)
                .aspectRatio(ratio, contentMode: .fit)
                .overlay { picture }
                .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
            caption
                .foregroundStyle(PaperInk.polaroid)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: strip, maxHeight: strip, alignment: .leading)
        }
        .padding([.horizontal, .top], border)
        .background(Color.white, in: RoundedRectangle(cornerRadius: corner, style: .continuous))
        .dynamicTypeSize(...DynamicTypeSize.xLarge)      // the strip has a fixed height
    }
}

extension Sky {
    /// "London · cloudy", the words under the polaroid.
    var polaroidCaption: String { "\(city) · \(condition.spokenName.localizedLowercase)" }
}

/// Turns something over in place, like a card. With Reduce Motion it fades from one side to the other.
struct FlipCard<Front: View, Back: View>: View {
    let flipped: Bool
    @ViewBuilder var front: Front
    @ViewBuilder var back: Back

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        // Both sides are always there (one is invisible), so the arriving side is ready and sharp when it
        // comes into view. An invisible side can't be tapped, and VoiceOver skips it.
        ZStack {
            front.modifier(CardSide(turn: flipped ? 1 : 0, isBack: false, fades: reduceMotion))
            back.modifier(CardSide(turn: flipped ? 1 : 0, isBack: true, fades: reduceMotion))
        }
        .animation(.easeInOut(duration: reduceMotion ? 0.2 : 0.5), value: flipped)
    }
}

/// One side of the card. `turn` runs from 0 (front up) to 1 (back up), and SwiftUI calls this for every step.
private struct CardSide: ViewModifier, Animatable {
    var turn: Double
    let isBack: Bool
    let fades: Bool

    var animatableData: Double {
        get { turn }
        set { turn = newValue }
    }

    func body(content: Content) -> some View {
        content
            // The front goes from 0 to 180 degrees, the back from -180 to 0, so each side lies flat when it is up.
            .rotation3DEffect(.degrees(fades ? 0 : 180 * (isBack ? turn - 1 : turn)),
                              axis: (x: 0, y: 1, z: 0), perspective: 0.4)
            .opacity(visibility)
            .allowsHitTesting((turn >= 0.5) == isBack)
            .accessibilityHidden((turn >= 0.5) != isBack)
    }

    private var visibility: Double {
        if fades { return isBack ? turn : 1 - turn }
        return (turn >= 0.5) == isBack ? 1 : 0       // edge-on halfway, so nobody sees the sides swap
    }
}
