import SwiftUI

// Glassy and frozen surfaces, for the "floating over a soft scene" feel
// (like the globe screen with small frosted buttons and labels around it).
//
//  csGlass(in:)     real Liquid Glass on iOS 26 and later; a frosted material on iOS 18-25.
//  csFrozen(in:)    our own "ice" look: frosted blur, a cool white sheen, tiny frost
//                   speckles and a bright icy rim. Use it for a few special cards and labels.
//
// Both are modifiers you put on any view:
//     Text("128 skies today").padding().csFrozen(in: Capsule())

extension View {
    /// Native glass on iOS 26+, frosted material before that.
    @ViewBuilder
    func csGlass<S: InsettableShape>(in shape: S, tint: Color? = nil) -> some View {
        if #available(iOS 26.0, *) {
            if let tint {
                self.glassEffect(.regular.tint(tint), in: shape)
            } else {
                self.glassEffect(.regular, in: shape)
            }
        } else {
            self
                .background(.ultraThinMaterial, in: shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.45), lineWidth: 1))
                .shadow(color: Color.csInk.opacity(0.08), radius: 10, y: 4)
        }
    }

    /// Frozen, icy surface.
    func csFrozen<S: InsettableShape>(in shape: S) -> some View {
        modifier(CSFrozenModifier(shape: shape))
    }
}

private struct CSFrozenModifier<S: InsettableShape>: ViewModifier {
    let shape: S
    @Environment(\.colorScheme) private var scheme

    private var isDark: Bool { scheme == .dark }

    func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    // 1. Frosted blur: the scene behind softly shows through.
                    shape.fill(.ultraThinMaterial)

                    // 2. Cool sheen, like light across ice.
                    shape.fill(LinearGradient(
                        colors: isDark
                            ? [CSPalette.sky400.opacity(0.28), CSPalette.sky800.opacity(0.22), .white.opacity(0.06)]
                            : [.white.opacity(0.65), CSPalette.sky100.opacity(0.45), .white.opacity(0.2)],
                        startPoint: .topLeading, endPoint: .bottomTrailing))

                    // 3. Tiny frost crystals.
                    FrostSpeckle(dark: isDark).clipShape(shape)
                }
            }
            // 4. Bright icy rim: strongest on the top-left where light hits.
            .overlay {
                shape.strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(isDark ? 0.7 : 1), CSPalette.sky400.opacity(0.5), .white.opacity(isDark ? 0.35 : 0.8)],
                        startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1.5)
            }
            .shadow(color: CSPalette.sky400.opacity(isDark ? 0.25 : 0.30), radius: 16, y: 8)
    }
}

/// Little white dots scattered the same way every time (so it never flickers).
private struct FrostSpeckle: View {
    let dark: Bool

    var body: some View {
        Canvas { ctx, size in
            var seed: UInt64 = 42
            func next() -> Double {
                seed = seed &* 6364136223846793005 &+ 1442695040888963407
                return Double((seed >> 33) % 10_000) / 10_000
            }
            let count = Int(size.width * size.height / 240)
            for _ in 0..<count {
                let x = next() * size.width
                let y = next() * size.height
                let r = 0.4 + next() * 0.9
                let alpha = (dark ? 0.12 : 0.25) + next() * (dark ? 0.25 : 0.4)
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)),
                         with: .color(.white.opacity(alpha)))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

// MARK: Ready-made pieces

/// A small frozen label: icon + text in a pill. Good for "128 skies today".
struct CSFrozenLabel: View {
    let text: String
    var systemImage: String? = nil

    var body: some View {
        HStack(spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(.subheadline, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.csSecondary)
                    .accessibilityHidden(true)
            }
            Text(text)
                .font(.system(.subheadline, design: .rounded, weight: .bold))
                .foregroundStyle(Color.csInk)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 44)
        .csFrozen(in: Capsule())
        .accessibilityElement(children: .combine)
    }
}

/// A big soft glass card for content on top of a scene.
struct CSGlassCard<Content: View>: View {
    var frozen = false
    @ViewBuilder var content: Content

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous)
        Group {
            if frozen {
                content.padding(CSSpace.l).csFrozen(in: shape)
            } else {
                content.padding(CSSpace.l).csGlass(in: shape)
            }
        }
    }
}

// MARK: Cute floating details (tiny clouds and sparkles)

/// A small decoration that drifts up and down. Stays still when Reduce Motion is on.
struct FloatingDecor: View {
    let systemImage: String
    var size: CGFloat = 22
    var color: Color = .white
    var delay: Double = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var up = false

    var body: some View {
        Image(systemName: systemImage)
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(color)
            .shadow(color: CSPalette.sky400.opacity(0.35), radius: 6, y: 3)
            .offset(y: (!reduceMotion && up) ? -8 : 0)
            .animation(.easeInOut(duration: 2.4).delay(delay).repeatForever(autoreverses: true), value: up)
            .onAppear { if !reduceMotion { up = true } }
            .accessibilityHidden(true)
    }
}
