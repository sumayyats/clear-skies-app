import SwiftUI
import CoreText

// The typewriter face for letters: Special Elite by Astigmatic (Apache License 2.0, so it may ship
// in the app; the licence text is in Resources/Fonts). It is only for what is written on the
// letter's paper: the envelope, the letter, the polaroid and its back. Everything else is SF Pro Rounded.
//
// It has the accents used by most languages written in Latin letters. For anything it can't draw
// (Vietnamese accents, Arabic, Chinese, Cyrillic...) iOS quietly uses its own font for those characters.
//
// Usage:  Text("Dear stranger,").font(.csLetter)

enum LetterFont {
    /// The font's internal name (not the file name).
    static let name = "SpecialElite-Regular"

    /// Tells iOS about the font file. Called once when the app starts.
    /// Returns false if the file is missing; letters then fall back to the system font.
    @discardableResult
    static func register(in bundle: Bundle = .main) -> Bool {
        guard let url = bundle.url(forResource: name, withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }
}

extension Font {
    /// Letter text. Grows and shrinks with the Dynamic Type setting, like body text.
    static let csLetter = Font.custom(LetterFont.name, size: 17, relativeTo: .body)
    /// Small typewriter text, for example the caption on a polaroid.
    static let csLetterSmall = Font.custom(LetterFont.name, size: 15, relativeTo: .subheadline)
    /// The back of the photo: the place name, and the small labels.
    static let csLetterTitle = Font.custom(LetterFont.name, size: 30, relativeTo: .title)
    static let csLetterCaption = Font.custom(LetterFont.name, size: 13, relativeTo: .footnote)
}
