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
    @State private var turning = false           // true while the photo turns over
    @State private var sharePicture: Image?      // made once the photo has loaded

    var body: some View {
        ZStack {
            SceneBackground()
            VStack(spacing: 0) {
                topBar.zIndex(1)          // a turning or scrolling page stays behind the buttons
                switch stage {
                case .envelope, .seal: arriving.transition(.opacity)
                // One case for both sides, so the page turns over in place instead of being swapped.
                case .letter, .photoBack:
                    FlipCard(flipped: stage == .photoBack) {
                        LetterPage(sky: sky, photoURL: env.skies.photoURL(for: sky)) { turn(to: .photoBack) }
                    } back: {
                        PhotoBack(sky: sky)
                    }
                    .overlay(alignment: .bottom) {
                        if stage == .photoBack { flipButton.transition(.opacity) }
                    }
                    // Opening: the letter grows out of the middle, where the envelope was.
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.6).combined(with: .opacity))
                }
            }
        }
        .task { await makeSharePicture() }
        .sensoryFeedback(.impact(weight: .light), trigger: stage)
        .accessibilityAction(.escape) { goBack() }
        .pageFollowsTheme()
    }

    private func go(_ next: Stage) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.45)) { stage = next }
    }

    /// Turns the photo over. Taps do nothing until it lies flat again: changing direction halfway once made it stick.
    private func turn(to side: Stage) {
        guard !turning else { return }
        turning = true
        go(side)
        Task {
            try? await Task.sleep(for: .seconds(0.55))      // a little longer than the turn in FlipCard
            turning = false
        }
    }

    private func goBack() {
        guard !turning else { return }
        if stage == .photoBack { turn(to: .letter) } else { dismiss() }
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

    /// Stays still while the photo turns.
    private var flipButton: some View {
        Button { turn(to: .letter) } label: {
            Text("Flip to photo")
                .font(.csButton)
                .foregroundStyle(Color.csInk)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(Color.csBackground, in: Capsule())
                .overlay(Capsule().strokeBorder(Color.csBorder, lineWidth: 1))
                .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
        .padding(.horizontal, CSSpace.xl)
        .padding(.bottom, CSSpace.xl)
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
