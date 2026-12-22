import SwiftUI

// The see-through white surface behind everything that floats on Home (weather pill, zoom buttons,
// search bar): white at 66%, a soft blur behind it, a white edge and a gentle shadow.
// Figma keeps it light in every theme, Night included, so Home puts these controls in light mode.

extension View {
    func homeSurface<S: InsettableShape>(in shape: S) -> some View {
        self
            .background {
                shape.fill(.ultraThinMaterial)
                shape.fill(Color.white.opacity(0.66))
            }
            .overlay(shape.strokeBorder(Color.white, lineWidth: 1.5))
            .shadow(color: Color(csHex: 0x2B1A10).opacity(0.1), radius: 9, y: 6)
    }
}

/// Shrinks a touch when pressed (not with Reduce Motion). For buttons that draw their own background.
struct PressableStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(isEnabled ? 1 : 0.4)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.95 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

/// The white round button on sheets (close, envelope): 44pt with a soft shadow.
struct SheetRoundButton: View {
    let icon: CSIcon.Name
    let label: LocalizedStringKey
    var diameter: CGFloat = 44
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            CSIcon(icon, size: diameter * 0.455)     // 20pt icon in a 44pt button, as in Figma
                .foregroundStyle(Color.csInk)
                .sheetRound(diameter)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}

extension View {
    /// The white circle itself, for things that aren't a plain button (Share, the "..." menu).
    func sheetRound(_ diameter: CGFloat = 44) -> some View {
        self
            .frame(width: diameter, height: diameter)
            .background(Color.csBackground, in: Circle())
            .shadow(color: .black.opacity(0.1), radius: 4, y: 2)
            .contentShape(Circle())
    }
}

extension Color {
    /// A colour from a Figma hex value, for example `Color(csHex: 0xB9541C)`.
    init(csHex hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}
