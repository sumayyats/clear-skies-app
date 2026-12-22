import SwiftUI

// The thin line icons drawn in Figma (gear, plus, envelope, bookmark...).
// They live in Assets.xcassets/Icons as SVGs and take whatever colour you give them:
//     CSIcon(.settings, size: 22).foregroundStyle(Color.csInk)
// They are decoration: the button around them carries the VoiceOver label.

struct CSIcon: View {
    enum Name: String {
        case settings = "UISettings", sparkle = "UISparkle", plus = "UIPlus", minus = "UIMinus"
        case list = "UIList", camera = "UICamera", search = "UISearch", filter = "UIFilter"
        case envelope = "UIEnvelope", close = "UIClose", bookmark = "UIBookmark", chevron = "UIChevron"
        case back = "UIBack", share = "UIShare", pin = "UIPin", turn = "UITurn", retake = "UIRetake", tick = "UITick"
    }

    let name: Name
    var size: CGFloat

    init(_ name: Name, size: CGFloat = 20) {
        self.name = name
        self.size = size
    }

    var body: some View {
        Image(decorative: name.rawValue)       // "decorative" = VoiceOver never reads it
            .renderingMode(.template)
            .resizable()
            .frame(width: size, height: size)
    }
}
