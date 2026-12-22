import SwiftUI

// The open letter with its polaroid taped on top (Figma 04). A long letter scrolls.

struct LetterPage: View {
    let sky: Sky
    var photoURL: URL?
    var onFlip: () -> Void

    var body: some View {
        ScrollView {
            words
                .padding(.horizontal, 26)
                .padding(.top, 178)            // the polaroid hangs over the top of the paper
                .padding(.bottom, 50)
                .frame(maxWidth: 460, minHeight: 476, alignment: .topLeading)
                .background { PaperSheet(corner: 4) }
                .padding(.top, 128)
                .overlay(alignment: .top) { polaroid }
                .padding(.horizontal, 26)
                .padding(.top, 26)
                .padding(.bottom, 60)
                .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .scrollClipDisabled()          // or the top of the flag is cut off
    }

    private var words: some View {
        VStack(alignment: .leading, spacing: 26) {
            Text(LetterText.greeting)
            if let letter = sky.letter { Text(verbatim: letter) }
            Text(LetterText.signature(city: sky.city))
        }
        .font(.csLetter)
        .lineSpacing(8)
        .foregroundStyle(PaperInk.letter)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var polaroid: some View {
        Button(action: onFlip) {
            PolaroidFrame(caption: Text(sky.polaroidCaption).font(.csLetter)) {
                SkyThumb(sky: sky, url: photoURL, symbolSize: 90, pixels: 900)
            }
            .frame(width: 220)
            .shadow(color: Color(csHex: 0x2B1A10).opacity(0.28), radius: 14, y: 14)
            .rotationEffect(.degrees(-4))
            .overlay(alignment: .top) {
                RoundedRectangle(cornerRadius: 2)                  // the piece of tape
                    .fill(Color(csHex: 0xF3D9A6).opacity(0.8))
                    .frame(width: 95, height: 24)
                    .rotationEffect(.degrees(5))
                    .offset(x: -12, y: -12)
            }
            .overlay(alignment: .topTrailing) {
                CountryFlag(code: sky.countryCode, size: 53)
                    .shadow(color: .black.opacity(0.2), radius: 2, y: 4)
                    .rotationEffect(.degrees(5))
                    .offset(x: 12, y: -34)
            }
        }
        .buttonStyle(PressableStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SkyText.spokenSummary(sky))
        .accessibilityHint("Shows the back of the photo")
        .accessibilityAddTraits(.isButton)
    }
}
