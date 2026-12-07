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

    @State private var index: Int
    @State private var progress = 0.0
    @State private var holding = false
    @State private var dragY: CGFloat = 0
    @State private var showReport = false
    @State private var showBlock = false
    @State private var thanks: String?

    private let secondsPerSky = 4.0

    init(reel: StoryReel, onBlocked: @escaping () -> Void = {}) {
        self.reel = reel
        self.onBlocked = onBlocked
        _index = State(initialValue: min(max(0, reel.start), max(0, reel.skies.count - 1)))
    }

    private var sky: Sky { reel.skies[index] }
    private var paused: Bool { holding || showReport || showBlock || thanks != nil }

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
        .confirmationDialog("Why are you reporting this?", isPresented: $showReport, titleVisibility: .visible) {
            ForEach(ReportReason.allCases) { reason in
                Button(reason.title) { Task { await report(reason) } }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Hide everything from this person?", isPresented: $showBlock, titleVisibility: .visible) {
            Button("Block", role: .destructive) { Task { await block() } }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You won't see their skies on this phone. They won't be told.")
        }
        .alert(thanks ?? "", isPresented: Binding(get: { thanks != nil }, set: { if !$0 { thanks = nil } })) {
            Button("OK") {}
        }
        // VoiceOver users can't "tap the right side", so give them actions instead.
        .accessibilityAction(named: "Next sky") { next() }
        .accessibilityAction(named: "Previous sky") { previous() }
        .accessibilityAction(.escape) { dismiss() }
    }

    // MARK: Playing

    /// Fills the progress bar over 4 seconds, then moves on. Restarts whenever `index` changes.
    private func play() async {
        progress = 0
        env.seen.mark(sky.id)          // watching a sky removes it from the "new" count
        guard !reduceMotion else { progress = 1; return }
        let tick = 0.03
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(tick))
            if paused { continue }
            progress += tick / secondsPerSky
            if progress >= 1 {
                next()
                return
            }
        }
    }

    private func next() {
        if index + 1 < reel.skies.count { index += 1 } else { dismiss() }
    }

    private func previous() {
        if progress > 0.15 || index == 0 { progress = 0; Task { await play() } } else { index -= 1 }
    }

    // MARK: Pieces

    private var photo: some View {
        GeometryReader { geo in
            SkyThumb(sky: sky, url: env.skies.photoURL(for: sky), symbolSize: 110)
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
        HStack(spacing: 0) {
            Color.clear.contentShape(Rectangle())
                .onTapGesture { previous() }
                .frame(maxWidth: .infinity)
            Color.clear.contentShape(Rectangle())
                .onTapGesture { next() }
                .frame(maxWidth: .infinity)
                .layoutPriority(1)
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
                                .frame(width: geo.size.width * (i < index ? 1 : (i == index ? progress : 0)))
                        }
                    }
            }
        }
        .padding(.horizontal, CSSpace.m)
        .accessibilityHidden(true)
    }

    private var header: some View {
        HStack(spacing: CSSpace.xs) {
            CountryFlag(code: sky.countryCode, size: 34)
            VStack(alignment: .leading, spacing: 1) {
                Text(sky.city)
                    .font(.system(.headline, design: .rounded, weight: .heavy))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(sky.hazeLevel.title)
                    Text("·")
                    Text(SkyText.postedAgo(sky.createdAt))
                    if sky.isSample { SampleBadge() }
                }
                .font(.csCaption)
                .foregroundStyle(.white.opacity(0.85))
                // "About 120 km from Kuching", only when you've set a home city.
                if let away = SkyText.distanceFromHome(sky, home: env.homeCity.city) {
                    Text(away)
                        .font(.csCaption)
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(.white)
            Spacer(minLength: 0)
            Menu {
                Button { showReport = true } label: { Label("Report", systemImage: "flag") }
                Button(role: .destructive) { showBlock = true } label: { Label("Block this person", systemImage: "hand.raised") }
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuStyle(.button)
            .buttonStyle(DarkRoundButtonStyle())
            .accessibilityLabel("More options")
            Button { dismiss() } label: { Image(systemName: "xmark") }
                .buttonStyle(DarkRoundButtonStyle())
                .accessibilityLabel("Close")
        }
        .padding(.horizontal, CSSpace.m)
        .padding(.top, CSSpace.s)
    }

    private var details: some View {
        VStack(alignment: .leading, spacing: CSSpace.xs) {
            if let note = sky.note, !note.isEmpty, !sky.isSample {
                Text(note)
                    .font(.csBody)
                    .foregroundStyle(.white)
                    .shadow(color: .black.opacity(0.4), radius: 4, y: 1)
            }
            if !sky.tags.isEmpty || sky.aqi != nil {
                FlowLayout(spacing: 8) {
                    ForEach(sky.tags, id: \.self) { raw in
                        pill(SkyTag(rawValue: raw)?.title ?? raw)
                    }
                    if let aqi = sky.aqi { pill("AQI \(aqi)") }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, CSSpace.m)
        .padding(.bottom, CSSpace.xl)
    }

    private func pill(_ text: String) -> some View {
        Text(text)
            .font(.system(.footnote, design: .rounded, weight: .bold))
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .frame(minHeight: 32)
            .background(.white.opacity(0.2), in: Capsule())
    }

    // MARK: Report and Block

    private func report(_ reason: ReportReason) async {
        do {
            try await env.skies.report(skyID: sky.id, reason: reason.title)
            thanks = "Thanks for telling us. We'll take a look."
        } catch {
            thanks = error.localizedDescription
        }
    }

    private func block() async {
        await env.skies.block(authorID: sky.authorId)
        onBlocked()
        dismiss()
    }
}
