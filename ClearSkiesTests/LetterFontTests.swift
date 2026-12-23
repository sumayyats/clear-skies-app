import Testing
import UIKit
@testable import ClearSkies

struct LetterFontTests {
    @Test func typewriterFontIsInTheApp() {
        // The app registers the font when it starts (the tests run inside the app).
        #expect(Bundle.main.url(forResource: LetterFont.name, withExtension: "ttf") != nil)
        #expect(UIFont(name: LetterFont.name, size: 17) != nil)
    }
}
