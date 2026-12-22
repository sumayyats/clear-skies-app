import SwiftUI

// The photo bubbles on the globe. RealityKit tells us (about 30 times a second while the globe moves)
// where each city is on screen; this view puts a bubble there, grouping close ones together.
// It is its own view on purpose: when the positions change, only THIS redraws.

struct PinsLayer: View {
    let motion: GlobeMotion
    let lookup: [UUID: Sky]
    /// Opens one place, with its skies (newest first).
    var onOpen: ([Sky]) -> Void
    /// Goes closer to a spot (on the globe, then on the map).
    var zoomIn: (_ lat: Double, _ lng: Double) -> Void

    @Environment(AppEnvironment.self) private var env

    /// Groups pins that would overlap on screen. Newest skies come first, so they win when grouping.
    private func makeClusters(_ projected: [UUID: GlobeMotion.ProjectedPin]) -> [GlobeMath.Cluster<UUID>] {
        var points: [(id: UUID, point: CGPoint)] = []
        points.reserveCapacity(projected.count)
        for target in motion.targets {
            if let pin = projected[target.id] { points.append((target.id, pin.point)) }
        }
        return GlobeMath.cluster(points, radius: 62)   // about a bubble wide, so they never pile up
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
                Group {
                    if !group.isEmpty {
                        StoryBubble(skies: group, unseen: unseen) {
                            // Several cities: zoom in first, so the person picks the exact one.
                            let summary = AreaSummary(skies: group)
                            if summary.cityCount > 1 { zoomIn(summary.center.lat, summary.center.lng) } else { onOpen(group) }
                        }
                    }
                }
                .position(cluster.center)
                .opacity(0.35 + 0.65 * facing)   // fade gently near the edge
            }
        }
    }
}

// MARK: - Depth: a soft glow around the ball and shading on it (values from the Figma globe)

struct GlobeGlow: View {
    let motion: GlobeMotion
    let size: CGSize
    let theme: GlobeTheme

    var body: some View {
        // The timeline only ticks while the globe is flying, so a still globe costs nothing.
        TimelineView(.animation(paused: motion.flight == nil)) { context in
            let r = GlobeMath.screenRadius(distance: motion.live(at: context.date).distance(in: size), size: size)
            // An overlay on a flexible clear view, so a big circle can't stretch the layout.
            Color.clear.overlay {
                Circle().fill(theme.glow.opacity(0.35)).frame(width: r * 2, height: r * 2).blur(radius: 20)
            }
        }
        .allowsHitTesting(false)
    }
}

struct GlobeShading: View {
    let motion: GlobeMotion
    let size: CGSize
    let theme: GlobeTheme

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
            // Darker towards the edge, so it reads as round.
            Circle().fill(RadialGradient(stops: [.init(color: .clear, location: 0),
                                                 .init(color: theme.edgeShade.opacity(0), location: 0.45),
                                                 .init(color: theme.edgeShade.opacity(0.06), location: 0.75),
                                                 .init(color: theme.edgeShade.opacity(0.38), location: 1)],
                                         center: UnitPoint(x: 0.386, y: 0.343), startRadius: 0, endRadius: r * 1.43))
            // A soft highlight at the top left, like light from the sky.
            Circle().fill(RadialGradient(colors: [.white.opacity(0.4), .clear],
                                         center: UnitPoint(x: 0.318, y: 0.265), startRadius: 0, endRadius: r * 0.65))
        }
        .frame(width: r * 2, height: r * 2)
    }
}
