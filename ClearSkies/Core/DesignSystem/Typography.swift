import SwiftUI

// Type scale from Figma: one rounded family (SF Pro Rounded), heavy and tight for
// headlines, friendly and roomy for everything else.
//
// Figma's sizes are for a big web canvas (Display is 96pt!). On iPhone we map each role
// to an iOS "text style" so text also grows and shrinks with the user's Dynamic Type setting:
//
//   Figma role              Figma spec            iOS text style used here
//   Display                 Heavy 96 / -3.5%      .largeTitle  heavy
//   Headline                Heavy 56 / -3%        .title       heavy
//   Title                   Bold 30 / -2%         .title       bold
//   Subtitle                Semibold 20           .title3      semibold
//   Body                    Regular 17 / 26       .body        regular
//   Button label            Semibold 17           .body        semibold
//   Caption                 Medium 13             .footnote    medium

extension Font {
    static let csDisplay = Font.system(.largeTitle, design: .rounded, weight: .heavy)
    static let csHeadline = Font.system(.title, design: .rounded, weight: .heavy)
    static let csTitle = Font.system(.title, design: .rounded, weight: .bold)
    static let csSubtitle = Font.system(.title3, design: .rounded, weight: .semibold)
    static let csBody = Font.system(.body, design: .rounded, weight: .regular)
    static let csButton = Font.system(.body, design: .rounded, weight: .semibold)
    static let csButtonSmall = Font.system(.subheadline, design: .rounded, weight: .semibold)
    static let csCaption = Font.system(.footnote, design: .rounded, weight: .medium)
}

extension View {
    /// Headlines are set tight (negative letter spacing) like the Figma brand page.
    func csTightHeading() -> some View {
        self.tracking(-0.5)
    }
}
