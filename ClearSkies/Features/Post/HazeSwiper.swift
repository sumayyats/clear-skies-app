import SwiftUI

// "How does the sky look?" as a little pill tag sitting ON the photo (bottom centre).
// Swipe the photo left or right (the tag follows your finger) to flip through Clear, Cloudy, Rainy, Hazy, Heavy haze and Red sky,
// or tap the pill to go to the next one. It always has a choice (starts on Clear).
// Small dots under the polaroid show where you are.

/// The pill printed on the photo: icon in a white circle + the name, on a soft tint of the haze colour.
struct HazeTagPill: View {
    let level: HazeLevel

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: level.symbol)
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(level.color)
            Text(level.title)
                .font(.system(.subheadline, design: .rounded, weight: .heavy))
                .foregroundStyle(Color.csInk)
                .lineLimit(1)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 38)
        .background {
            // A gentle two-tone tint (white into the haze colour), like a sticker.
            Capsule().fill(LinearGradient(colors: [Color.white.opacity(0.95), level.color.opacity(0.55)],
                                          startPoint: .leading, endPoint: .trailing))
                .background(Capsule().fill(.white))
        }
        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
        .environment(\.colorScheme, .light)   // always dark text on the light pill, even on the dark camera screen
    }
}

/// How far the finger has dragged. A tiny shared object so ONLY the pills redraw while you drag
/// (not the photo and the rest of the screen). That keeps the swipe smooth.
@Observable
final class TagDrag {
    var x: CGFloat = 0
}

/// Adds the tag to the photo. Swipe the photo and the tag FOLLOWS your finger: the next one slides in
/// as the old one slides out, and when you let go it settles with a little spring (like Locket).
struct HazeTagOverlay: ViewModifier {
    @Binding var selection: HazeLevel?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var drag = TagDrag()

    private let levels = HazeLevel.allCases
    /// Distance between two tags while sliding.
    static let spacing: CGFloat = 150
    private var current: HazeLevel { selection ?? .clear }
    private var index: Int { levels.firstIndex(of: current) ?? 0 }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .bottom) {
                HazeTagStack(drag: drag, index: index, reduceMotion: reduceMotion) { step(1, wrap: true) }
                    .padding(.bottom, 16)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("How does the sky look")
                    .accessibilityValue(current.spokenName)
                    .accessibilityHint("Swipe up or down to change")
                    .accessibilityAdjustableAction { direction in
                        if direction == .increment { step(1) } else { step(-1) }
                    }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 6)
                    .onChanged { drag.x = $0.translation.width }
                    .onEnded { value in
                        // Use where the swipe was HEADING, so a quick flick counts even if it was short.
                        let heading = value.predictedEndTranslation.width
                        let by = heading < -Self.spacing * 0.5 ? 1 : heading > Self.spacing * 0.5 ? -1 : 0
                        step(by)
                    }
            )
            .onAppear { if selection == nil { selection = .clear } }
            .sensoryFeedback(.selection, trigger: selection)
    }

    /// Moves to another tag and lets go of the drag, in ONE animation so it glides from where the finger left it.
    private func step(_ by: Int, wrap: Bool = false) {
        var next = index + by
        if wrap { next = (next + levels.count) % levels.count }
        next = min(max(next, 0), levels.count - 1)
        withAnimation(reduceMotion ? nil : .spring(response: 0.38, dampingFraction: 0.8)) {
            selection = levels[next]
            drag.x = 0
        }
    }
}

/// All six tags in a row, placed by one number: how far along the row we are.
/// The one in the middle is fully visible; neighbours fade and shrink as they slide away.
private struct HazeTagStack: View {
    var drag: TagDrag
    let index: Int
    let reduceMotion: Bool
    let onTap: () -> Void

    private let levels = HazeLevel.allCases

    var body: some View {
        let last = Double(levels.count - 1)
        // Swiping left (negative) moves toward the next tag. Past either end it resists, like a rubber band.
        let raw = Double(index) - Double(drag.x) / Double(HazeTagOverlay.spacing)
        let position = raw < 0 ? raw * 0.35 : raw > last ? last + (raw - last) * 0.35 : raw

        ZStack {
            ForEach(Array(levels.enumerated()), id: \.element) { i, level in
                let rel = Double(i) - position          // 0 = in the middle, ±1 = one step away
                let away = min(abs(rel), 1)
                HazeTagPill(level: level)
                    .offset(x: reduceMotion ? 0 : CGFloat(rel) * HazeTagOverlay.spacing)
                    .opacity(reduceMotion ? (i == index ? 1 : 0) : 1 - away)
                    .scaleEffect(reduceMotion ? 1 : 1 - 0.12 * away)
                    .allowsHitTesting(false)
            }
        }
        .frame(height: 44)
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)       // a tap also moves to the next tag
    }
}

extension View {
    func hazeTagOverlay(_ selection: Binding<HazeLevel?>) -> some View {
        modifier(HazeTagOverlay(selection: selection))
    }
}

/// Small dots showing which of the four sky tags is chosen.
struct HazeDots: View {
    let selection: HazeLevel?

    var body: some View {
        HStack(spacing: 6) {
            ForEach(HazeLevel.allCases) { level in
                let on = (selection ?? .clear) == level
                Capsule()
                    .fill(on ? level.color : Color.csBorder)
                    .frame(width: on ? 18 : 7, height: 7)
            }
        }
        .animation(.spring(duration: 0.3), value: selection)
        .accessibilityHidden(true)
    }
}
