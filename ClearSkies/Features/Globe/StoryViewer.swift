import SwiftUI

// Full-screen stories of the skies you tapped on the map (the flow is like Snapchat's map):
//  - Each sky plays for 4 seconds, then the next one starts. Bars at the top show progress.
//  - Tap the right side for the next sky, the left side for the previous one.
//  - Touch and hold to pause. Swipe down (or tap X) to close.
//  - With Reduce Motion on, nothing auto-plays: you move on by tapping.
//  - Every sky has Report and Block in the "..." menu (App Review requires this).

struct StoryReel: Identifiable {
    let id = UUID()
    var skies: [Sky]        // newest first
    var start = 0
}

struct StoryViewer: View {
    let reel: StoryReel
    var onBlocked: () -> Void = {}

    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var position: StoryPosition
    @State private var holding = false
    @State private var dragY: CGFloat = 0
    @State private var menuBusy = false      // "...", Report or Block is open
    @State private var letter: Sky?          // the letter opened from this story

    init(reel: StoryReel, onBlocked: @escaping () -> Void = {}) {
        self.reel = reel
        self.onBlocked = onBlocked
        _position = State(initialValue: StoryPosition(count: reel.skies.count, start: reel.start))
    }

    private var index: Int { position.index }
    private var sky: Sky { reel.skies[index] }
    private var paused: Bool { holding || menuBusy || letter != nil }

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            photo
            scrims
            tapZones
            VStack(spacing: 0) {
                progressBars
                header
                Spacer()
                details
            }
            .padding(.top, CSSpace.xs)
        }
        .offset(y: max(0, dragY))
        .opacity(1 - min(0.4, Double(dragY) / 500))
        .simultaneousGesture(
            DragGesture(minimumDistance: 12)
                .onChanged { dragY = $0.translation.height }
                .onEnded { value in
                    if value.translation.height > 120 { dismiss() }
                    else { withAnimation(.spring(duration: 0.3)) { dragY = 0 } }
                }
        )
        .task(id: index) { await play() }
        .preferredColorScheme(.dark)
        .sensoryFeedback(.selection, trigger: index)
        .fullScreenCover(item: $letter) { sky in
            LetterView(sky: sky) {
                onBlocked()
                dismiss()
            }
        }
        // VoiceOver users can't "tap the right side", so give them actions instead.
        .accessibilityAction(named: "Next sky") { next() }
        .accessibilityAction(named: "Previous sky") { previous() }
        .accessibilityAction(.escape) { dismiss() }
    }

    // MARK: Playing

    /// Fills the progress bar over 4 seconds, then moves on. Restarts whenever `index` changes.
    private func play() async {
        env.seen.mark(sky.id)          // watching a sky removes it from the "new" count
        guard !reduceMotion else { return }
        let tick = 0.03
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(tick))
            if Task.isCancelled { return }       // you moved to another sky: its own turn has started
            if paused { continue }
            if position.play(for: tick) {
                next()
                return
            }
        }
    }

    private func next() {
        if !position.next() { dismiss() }
    }

    private func previous() {
        position.back(autoplays: !reduceMotion)      // the same `play` carries on: never start a second one
    }

    // MARK: Pieces

    private var photo: some View {
        GeometryReader { geo in
            SkyThumb(sky: sky, url: env.skies.photoURL(for: sky), symbolSize: 110, pixels: 1600)
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
        }
        .ignoresSafeArea()
        .id(sky.id)
        .transition(.opacity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(SkyText.spokenSummary(sky))
    }

    /// Soft dark fades so white text stays readable on any photo.
    private var scrims: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [.black.opacity(0.55), .clear], startPoint: .top, endPoint: .bottom)
                .frame(height: 170)
            Spacer()
            LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
                .frame(height: 240)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    /// Left third = back, the rest = forward. Touch and hold pauses.
    private var tapZones: some View {
        GeometryReader { geo in
            HStack(spacing: 0) {
                Color.clear.contentShape(Rectangle())
                    .frame(width: geo.size.width / 3)      // a fixed width, or the other side takes all the room
                    .onTapGesture { previous() }
                Color.clear.contentShape(Rectangle())
                    .onTapGesture { next() }
            }
        }
        .onLongPressGesture(minimumDuration: 0.25, maximumDistance: 40, perform: {}, onPressingChanged: { holding = $0 })
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var progressBars: some View {
        HStack(spacing: 4) {
            ForEach(reel.skies.indices, id: \.self) { i in
                Capsule()
                    .fill(.white.opacity(0.35))
                    .frame(height: 3)
                    .overlay(alignment: .leading) {
                        GeometryReader { geo in
                            Capsule().fill(.white)
                                .frame(width: geo.size.width * (i < index ? 1 : (i == index ? (reduceMotion ? 1 : position.progress) : 0)))
                        }
                    }
            }
        }
        .padding(.horizontal, CSSpace.m)
        .accessibilityHidden(true)
    }

    private var header: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: CSSpace.xs) {
                    Text(sky.city).font(.csSubtitle).lineLimit(1).minimumScaleFactor(0.7)
                    if sky.isSample { SampleBadge() }
                }
                Text("Posted \(SkyText.postedAgo(sky.createdAt))")
                    .font(.csCaption)
                    .foregroundStyle(.white.opacity(0.85))
                    .lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(.white)
            Spacer(minLength: 0)
            SafetyMenu(sky: sky, isBusy: $menuBusy) {
                onBlocked()
                dismiss()
            } label: {
                Image(systemName: "ellipsis").modifier(StoryRound())
            }
            Button { dismiss() } label: { Image(systemName: "xmark").modifier(StoryRound()) }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Close")
        }
        .padding(.horizontal, CSSpace.m)
        .padding(.top, CSSpace.s)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: CSSpace.s) {
            Text(sky.conditionLine)
                .font(.csBody.bold())
                .foregroundStyle(PaperInk.muted)
                .padding(.horizontal, CSSpace.m)
                .frame(minHeight: 44)
                .background(.white, in: Capsule())
            if let words = sky.letter {
                // A long letter is cut short here. Tap it to open the envelope and read it all.
                Button { letter = sky } label: {
                    Text(verbatim: words)
                        .font(.csBody)
                        .foregroundStyle(Color(csHex: 0x2B1A10))
                        .lineLimit(4)
                        .multilineTextAlignment(.leading)
                        .padding(.horizontal, CSSpace.m)
                        .padding(.vertical, 14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(PressableStyle())
                .accessibilityHint("Opens the letter")
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("Community report · \(SkyText.postedAgo(sky.createdAt))").font(.csBody)
                // "About 120 km from London", only when you've set a home city.
                if let away = SkyText.distanceFromHome(sky, home: env.homeCity.city) {
                    Text(away).font(.csCaption)
                }
            }
            .foregroundStyle(.white.opacity(0.9))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, CSSpace.l)
        .padding(.bottom, CSSpace.xl)
    }
}

/// The see-through round buttons at the top of a story.
private struct StoryRound: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 48, height: 48)
            .background(.white.opacity(0.1), in: Circle())
            .overlay(Circle().strokeBorder(.white.opacity(0.6), lineWidth: 1))
            .contentShape(Circle())
    }
}
