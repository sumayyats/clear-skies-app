import SwiftUI

// Spacing and corner-radius numbers from Figma ("Pill for anything you tap,
// 28px for cards and banners, 16px for inputs"). Use these instead of typing raw numbers,
// so the whole app can be tuned in one place.

enum CSSpace {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let s: CGFloat = 12
    static let m: CGFloat = 16      // default screen edge padding
    static let l: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
    static let huge: CGFloat = 48
}

enum CSRadius {
    static let input: CGFloat = 16
    static let inner: CGFloat = 24      // a photo inside a card
    static let card: CGFloat = 28       // cards and banners
    static let cardLarge: CGFloat = 32
    // Anything you tap is a pill: use `Capsule()` (fully rounded ends).
}

extension View {
    /// A big soft card: surface colour, 28pt corners, gentle shadow.
    func csCard(radius: CGFloat = CSRadius.card, padding: CGFloat = CSSpace.m) -> some View {
        self
            .padding(padding)
            .background(Color.csSurface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .shadow(color: .csInk.opacity(0.06), radius: 12, y: 4)
    }
}
