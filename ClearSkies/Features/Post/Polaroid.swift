import SwiftUI

// The photo shown like a real polaroid: thick white border, a bigger strip at the bottom
// for a caption, and (optionally) the country flag as a little stamp in the corner.
// `PolaroidFrame` can hold anything: the live camera, or the photo you just took.
// Also the playful "Sky!" sticker that pops on when a photo arrives.

struct PolaroidFrame<Content: View>: View {
    var caption: Text?
    var countryCode: String?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // The frame decides the shape (4:3 upright); whatever is inside fills it and is cropped.
            Rectangle()
                .fill(CSPalette.haze100)
                .aspectRatio(3 / 4, contentMode: .fit)
                .overlay { content }
                .clipped()

            (caption ?? Text(verbatim: " "))
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(CSPalette.haze700)
                .lineLimit(1)
                .padding(.horizontal, 4)
                .padding(.bottom, 8)
        }
        .padding(12)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 14, y: 8)
        .overlay(alignment: .topTrailing) {
            if let countryCode {
                FlagStamp(code: countryCode).offset(x: 10, y: -12)
            }
        }
    }
}

/// A polaroid of a still photo (or an empty placeholder).
struct Polaroid: View {
    var image: UIImage?
    var countryCode: String?
    var caption: String?

    var body: some View {
        PolaroidFrame(caption: caption.map { Text(verbatim: $0) }, countryCode: countryCode) {
            if let image {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "photo.badge.plus")
                        .font(.system(size: 40, weight: .semibold))
                    Text("Your sky goes here")
                        .font(.csCaption)
                }
                .foregroundStyle(CSPalette.haze500)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(image == nil ? "No photo yet" : "Your sky photo")
    }
}

/// A country flag inside a small postage stamp.
struct FlagStamp: View {
    let code: String

    var body: some View {
        CountryFlag(code: code, size: 34)
            .padding(7)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .strokeBorder(CSPalette.haze300, style: StrokeStyle(lineWidth: 1.5, dash: [3, 2]))
            )
            .rotationEffect(.degrees(8))
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
    }
}

/// Glossy "Sky!" sticker. Pops in with a spring; just appears when Reduce Motion is on.
struct SkySticker: View {
    var trigger: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = false

    var body: some View {
        Text("Sky!")
            .font(.system(size: 46, weight: .black, design: .rounded))
            .foregroundStyle(CSPalette.sky400)
            // A thick white outline, made from a few white copies around the text.
            .background {
                ZStack {
                    ForEach(0..<8, id: \.self) { i in
                        let angle = Double(i) / 8 * 2 * .pi
                        Text("Sky!")
                            .font(.system(size: 46, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .offset(x: cos(angle) * 4, y: sin(angle) * 4)
                    }
                }
            }
            .shadow(color: CSPalette.sky800.opacity(0.35), radius: 6, y: 4)
            .rotationEffect(.degrees(-10))
            .scaleEffect(shown ? 1 : 0.2)
            .opacity(shown ? 1 : 0)
            .accessibilityHidden(true)
            .onChange(of: trigger) {
                shown = false
                withAnimation(reduceMotion ? nil : .spring(duration: 0.45, bounce: 0.55)) { shown = true }
            }
            .onAppear { if trigger > 0 { shown = true } }
    }
}

#Preview {
    Polaroid(image: nil, countryCode: "ID", caption: "Palangka Raya")
        .frame(width: 260)
        .padding(40)
        .background(SceneBackground())
}
