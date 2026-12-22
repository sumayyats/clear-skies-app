import SwiftUI

// Reading a letter, full screen (Figma 03a, 03b, 04 and 05):
//   the envelope arrives → turn it over and see the wax seal → open it: the letter with its polaroid
//   → tap the polaroid to read the back of the photo.

struct LetterView: View {
    let sky: Sky
    /// Called after the writer was blocked.
    var onBlocked: () -> Void = {}

    enum Stage { case envelope, seal, letter, photoBack }

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var stage = Stage.envelope
    @State private var sharePicture: Image?      // made once the photo has loaded

    var body: some View {
        ZStack {
            SceneBackground()
            VStack(spacing: 0) {
                topBar
                switch stage {
                case .envelope, .seal: arriving.transition(.opacity)
                case .letter:
                    LetterPage(sky: sky, photoURL: env.skies.photoURL(for: sky)) { go(.photoBack) }
                        .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
                case .photoBack:
                    PhotoBack(sky: sky) { go(.letter) }.transition(.opacity)
                }
            }
        }
        .task { await makeSharePicture() }
        .sensoryFeedback(.impact(weight: .light), trigger: stage)
        .accessibilityAction(.escape) { goBack() }
    }

    private func go(_ next: Stage) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.45)) { stage = next }
    }

    private func goBack() {
        if stage == .photoBack { go(.letter) } else { dismiss() }
    }

    // MARK: Top bar

    private var topBar: some View {
        ZStack {
            if stage == .photoBack {
                Text("Back of the photo")
                    .font(.csSubtitle)
                    .foregroundStyle(Color.csInk)
                    .accessibilityAddTraits(.isHeader)
            }
            HStack(spacing: CSSpace.s) {
                SheetRoundButton(icon: .back, label: "Back", action: goBack)
                Spacer()
                if stage == .letter {
                    share
                    SafetyMenu(sky: sky) {
                        onBlocked()
                        dismiss()
                    } label: {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 17, weight: .bold))
                            .foregroundStyle(Color.csInk)
                            .sheetRound()
                    }
                }
            }
        }
        .padding(.horizontal, CSSpace.m)
        .padding(.vertical, CSSpace.xs)
    }

    // MARK: The envelope

    private var arriving: some View {
        VStack(spacing: 0) {
            VStack(spacing: 2) {
                Text("A letter from \(sky.city)")
                    .font(.csTitle).csTightHeading()
                    .foregroundStyle(Color.csInk)
                    .accessibilityAddTraits(.isHeader)
                Text("Someone wrote about their sky · \(SkyText.postedAgo(sky.createdAt))")
                    .font(.csCaption)
                    .foregroundStyle(Color.csInkMuted)
                if sky.isSample { SampleBadge() }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, CSSpace.m)
            .padding(.top, CSSpace.m)

            Spacer(minLength: CSSpace.m)
            Button(action: open) {
                FlipCard(flipped: stage == .seal) {
                    EnvelopeFront(sky: sky, photoURL: env.skies.thumbURL(for: sky))
                } back: {
                    EnvelopeBack()
                }
            }
            .buttonStyle(PressableStyle())
            .accessibilityHidden(true)          // the button below does the same
            Spacer(minLength: CSSpace.m)

            Button("Open letter", action: open)
                .buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
                .shadow(color: Color(csHex: 0x8F3E14).opacity(0.3), radius: 10, y: 8)
                .padding(.horizontal, CSSpace.xl)
                .padding(.bottom, CSSpace.xl)
        }
    }

    /// The first tap turns the envelope over, the second one breaks the seal.
    private func open() {
        if stage == .envelope {
            stage = .seal
        } else {
            env.seen.mark(sky.id)       // read: it no longer counts as new
            go(.letter)
        }
    }

    // MARK: Share (a picture of the polaroid, never a link to the letter)

    @ViewBuilder
    private var share: some View {
        if let sharePicture {
            ShareLink(item: sharePicture, preview: SharePreview(Text("The sky in \(sky.city)"), image: sharePicture)) {
                CSIcon(.share).foregroundStyle(Color.csInk).sheetRound()
            }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("Share this photo")
        }
    }

    private func makeSharePicture() async {
        var photo = sky.samplePhoto.flatMap { UIImage(named: $0) }
        if photo == nil, let url = env.skies.photoURL(for: sky) { photo = await PhotoLoader.load(url, pixels: 1600) }
        guard let photo else { return }          // no photo, nothing to share
        let renderer = ImageRenderer(content: ShareCard(sky: sky, photo: photo))
        renderer.scale = 3
        if let picture = renderer.uiImage { sharePicture = Image(uiImage: picture) }
    }
}

/// The picture you share: the polaroid on a soft sky.
private struct ShareCard: View {
    let sky: Sky
    let photo: UIImage

    var body: some View {
        PolaroidFrame(caption: Text(sky.polaroidCaption).font(.csLetter)) {
            Image(uiImage: photo).resizable().scaledToFill()
        }
        .frame(width: 260)
        .shadow(color: .black.opacity(0.2), radius: 14, y: 8)
        .padding(50)
        .background(LinearGradient(colors: [Color(csHex: 0xDCEBF6), .white, Color(csHex: 0xFBE3CA)],
                                   startPoint: .top, endPoint: .bottom))
        .environment(\.colorScheme, .light)
    }
}
