import SwiftUI

// The pins and map bubbles. RealityKit tells us (about 30 times a second while the globe moves)
// where each city is on screen; this view turns that into pins, grouping close ones into bubbles.
// It is its own view on purpose: when the positions change, only THIS redraws.

struct PinsLayer: View {
    let motion: GlobeMotion
    let lookup: [UUID: Sky]
    var onOpen: (StoryReel) -> Void
    /// Zooms the globe toward a place. Returns false when it can't zoom any closer.
    var zoomIn: (_ lat: Double, _ lng: Double) -> Bool

    @Environment(AppEnvironment.self) private var env

    /// Groups pins that would overlap on screen. Newest skies come first, so they win when grouping.
    private func makeClusters(_ projected: [UUID: GlobeMotion.ProjectedPin]) -> [GlobeMath.Cluster<UUID>] {
        var points: [(id: UUID, point: CGPoint)] = []
        points.reserveCapacity(projected.count)
        for target in motion.targets {
            if let pin = projected[target.id] { points.append((target.id, pin.point)) }
        }
        return GlobeMath.cluster(points, radius: 46)   // about a bubble wide, so they never pile up
    }

    var body: some View {
        // Read the positions FIRST, every time: that's how SwiftUI knows to redraw the pins
        // when RealityKit sends new positions (even if there were no pins on the first draw).
        let projected = motion.projected
        let seen = env.seen.ids          // reading this redraws the pins when you watch a sky

        let clusters = makeClusters(projected)

        ZStack {
            ForEach(clusters) { cluster in
                let group = cluster.members.compactMap { lookup[$0] }.sorted { $0.createdAt > $1.createdAt }
                let facing = cluster.members.compactMap { projected[$0]?.facing }.max() ?? 1
                // The number on a bubble = skies in it you haven't watched yet.
                let unseen = group.reduce(0) { $0 + (seen.contains($1.id) ? 0 : 1) }
                // Opening starts at the newest sky you haven't seen (or the newest, if you've seen all).
                let start = group.firstIndex { !seen.contains($0.id) } ?? 0
                Group {
                    if group.count == 1, let only = group.first {
                        SkyPin(sky: only, isNew: unseen > 0) { onOpen(StoryReel(skies: [only])) }
                    } else if !group.isEmpty {
                        StoryBubble(dominant: AreaSummary(skies: group).dominant, count: group.count, unseen: unseen) {
                            // Several different places: zoom in first so the person picks the exact area.
                            // Same place, or already as close as we go: open the preview.
                            let summary = AreaSummary(skies: group)
                            if summary.cityCount > 1, zoomIn(summary.center.lat, summary.center.lng) { return }
                            onOpen(StoryReel(skies: group, start: start))
                        }
                    }
                }
                .position(cluster.center)
                .opacity(0.35 + 0.65 * facing)   // fade gently near the edge
            }
        }
    }
}

// MARK: - Depth: a soft shadow under the ball and gentle shading on it

struct GlobeShadow: View {
    let motion: GlobeMotion
    let size: CGSize

    var body: some View {
        // The timeline only ticks while the globe is flying, so a still globe costs nothing.
        TimelineView(.animation(paused: motion.flight == nil)) { context in
            let r = GlobeMath.screenRadius(distance: motion.live(at: context.date).distance(in: size), size: size)
            Ellipse()
                .fill(Color.csInk.opacity(0.12))
                .frame(width: r * 1.5, height: r * 0.22)
                .blur(radius: 18)
                .offset(y: r * 1.12)
        }
        .allowsHitTesting(false)
    }
}

struct GlobeShading: View {
    let motion: GlobeMotion
    let size: CGSize
    let isDark: Bool

    var body: some View {
        // The circle can be wider than the screen when zoomed in. Drawing it as an overlay on a flexible
        // clear view stops it from stretching the layout (which used to push the whole globe off-centre).
        TimelineView(.animation(paused: motion.flight == nil)) { context in
            let r = GlobeMath.screenRadius(distance: motion.live(at: context.date).distance(in: size), size: size)
            Color.clear.overlay { shading(radius: r) }
        }
        .allowsHitTesting(false)
    }

    private func shading(radius r: CGFloat) -> some View {
        ZStack {
            // Darker towards the rim, so it reads as round.
            Circle().fill(RadialGradient(colors: [.clear, .clear, Color.black.opacity(0.06)],
                                         center: .center, startRadius: 0, endRadius: r))
            // A soft highlight at the top left, like light from the sky.
            Circle().fill(RadialGradient(colors: [Color.white.opacity(isDark ? 0.14 : 0.45), .clear],
                                         center: UnitPoint(x: 0.32, y: 0.28), startRadius: 0, endRadius: r * 0.9))
        }
        .frame(width: r * 2, height: r * 2)
    }
}

// MARK: - A single pin

struct SkyPin: View {
    let sky: Sky
    var isNew = false          // a sky you haven't watched yet gets a soft halo
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                // A still halo, not an endless animation: hundreds of pulsing pins kept the phone busy.
                if isNew {
                    Circle()
                        .fill(sky.hazeLevel.color.opacity(0.3))
                        .frame(width: 30, height: 30)
                }
                Circle()
                    .fill(sky.hazeLevel.color)
                    .frame(width: 16, height: 16)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2.5))
            }
            .frame(width: 44, height: 44)
            .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(SkyText.spokenSummary(sky))
        .accessibilityHint("Opens this sky")
    }
}
