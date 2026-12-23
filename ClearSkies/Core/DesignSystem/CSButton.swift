import SwiftUI

// Pill buttons from the Figma "Buttons" page. Every button is a pill; colour tells you
// what it does:
//   primary   orange: the main action (one per screen)
//   secondary peach: supporting action beside a primary
//   outline   white with ink border: neutral choices, filters, cancel
//   text      orange text, no fill: low-priority links
//   leaf      green: prevention, donating, success
//   ember     dark red: urgent or destructive only
//
// How to use it on a normal SwiftUI Button:
//     Button("Post your sky") { ... }
//         .buttonStyle(CSButtonStyle(kind: .primary))
//
// Because it is a real `Button`, VoiceOver, keyboard and haptics keep working.

enum CSButtonKind {
    case primary, secondary, outline, text, leaf, ember
}

enum CSButtonSize {
    case large   // 56pt, main actions on phones
    case medium  // 48pt
    case small   // 36pt, inside cards

    var height: CGFloat {
        switch self {
        case .large: 56
        case .medium: 48
        case .small: 36
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .large: 28
        case .medium: 22
        case .small: 16
        }
    }

    var font: Font { self == .small ? .csButtonSmall : .csButton }
}

struct CSButtonStyle: ButtonStyle {
    var kind: CSButtonKind = .primary
    var size: CSButtonSize = .large
    var fullWidth = false

    // `isEnabled` is true unless the view has `.disabled(true)`.
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed

        configuration.label
            .font(size.font)
            .foregroundStyle(foreground)
            .padding(.horizontal, kind == .text ? 20 : size.horizontalPadding)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .multilineTextAlignment(.center)
            .padding(.vertical, 6)
            .frame(minHeight: size.height)          // grows with very large text
            .background(background(pressed: pressed), in: Capsule())
            .overlay {
                if kind == .outline {
                    Capsule().strokeBorder(borderColor(pressed: pressed), lineWidth: 2)
                }
            }
            // Keep the tap area at least 44pt tall, even for the 36pt small button.
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            // Figma: "Pressed (scale 97%)". Skipped when Reduce Motion is on.
            .scaleEffect(pressed && !reduceMotion ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: pressed)
    }

    // MARK: Colours per kind and state

    private var foreground: Color {
        guard isEnabled else { return kind == .text ? .csDisabledText : .csDisabledText }
        switch kind {
        case .primary: return .csPrimaryForeground
        case .secondary: return .csOnSecondaryFill
        case .outline: return .csInk
        case .text: return .csPrimary
        case .leaf: return .csAccentForeground
        case .ember: return .csAlertForeground
        }
    }

    private func background(pressed: Bool) -> Color {
        guard isEnabled else {
            // Outline and text buttons stay see-through when disabled.
            return (kind == .outline || kind == .text) ? .clear : .csDisabledBackground
        }
        switch kind {
        case .primary: return pressed ? .csPrimaryPressed : .csPrimary
        case .secondary: return pressed ? .csSecondaryPressed : .csSecondaryFill
        case .outline: return pressed ? .csBorder : .csBackground
        case .text: return .clear
        case .leaf: return .csAccent
        case .ember: return .csAlert
        }
    }

    private func borderColor(pressed: Bool) -> Color {
        isEnabled ? .csInk : .csDisabledBackground
    }
}

// MARK: Round icon-only button (share, add, close)
// Figma: icon-only buttons are at least 44 wide and ALWAYS carry a label for VoiceOver.
struct CSIconButtonStyle: ButtonStyle {
    var outlined = false
    var diameter: CGFloat = 56

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .rounded, weight: .bold))
            .foregroundStyle(outlined ? Color.csInk : Color.csOnSecondaryFill)
            .frame(width: max(diameter, 44), height: max(diameter, 44))
            .background(outlined ? Color.csBackground : Color.csSecondaryFill, in: Circle())
            .overlay {
                if outlined { Circle().strokeBorder(Color.csInk, lineWidth: 2) }
            }
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

// MARK: Floating primary pill: the big "Post your sky" button
// Same solid brand orange as the primary button, just lifted with a soft shadow so it
// floats over the globe. Flat colour on purpose: no gradient.
struct CSFloatingButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        configuration.label
            .font(.csButton)
            .foregroundStyle(isEnabled ? Color.csPrimaryForeground : Color.csDisabledText)
            .padding(.horizontal, 28)
            .multilineTextAlignment(.center)
            .padding(.vertical, 6)
            .frame(minHeight: 56)                   // grows with very large text
            .background(isEnabled ? (pressed ? Color.csPrimaryPressed : Color.csPrimary) : Color.csDisabledBackground, in: Capsule())
            .shadow(color: Color.csInk.opacity(isEnabled ? 0.18 : 0), radius: pressed ? 6 : 14, y: pressed ? 2 : 6)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
            .scaleEffect(pressed && !reduceMotion ? 0.97 : 1)
            .animation(.spring(duration: 0.2), value: pressed)
    }
}

// MARK: Small round glass button for the corners of the globe screen
// Soft frosted circle (a "material") so the globe shows through behind it.
struct CSGlassButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.body, design: .rounded, weight: .semibold))
            .foregroundStyle(Color.csInk)
            .frame(width: 44, height: 44)
            .csGlass(in: Circle())
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.94 : 1)
            .animation(.spring(duration: 0.2), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == CSButtonStyle {
    static var csPrimary: CSButtonStyle { CSButtonStyle(kind: .primary) }
    static var csSecondary: CSButtonStyle { CSButtonStyle(kind: .secondary) }
    static var csOutline: CSButtonStyle { CSButtonStyle(kind: .outline) }
    static var csText: CSButtonStyle { CSButtonStyle(kind: .text) }
    static var csLeaf: CSButtonStyle { CSButtonStyle(kind: .leaf) }
    static var csEmber: CSButtonStyle { CSButtonStyle(kind: .ember) }
}
