import SwiftUI

// The white cards in Settings and its pages (Figma 11 and 15 to 18): a round picture on the left,
// a title, a small line under it, and something on the right. It is only the look: put it in a
// Button or a NavigationLink to make it do something.

struct CardRow: View {
    enum Picture {
        case none
        case icon(String)          // one of the painted icons in Assets.xcassets
        case line(CSIcon.Name)     // one of the thin line icons
        case flag(String)          // a country code
    }

    enum Ending {
        case none, arrow, tick, busy
        case word(LocalizedStringKey)
    }

    var picture = Picture.none
    let title: Text
    var detail: Text?
    var ending = Ending.arrow
    /// A peach card, for the one that is chosen now.
    var highlighted = false
    var minHeight: CGFloat = 60

    var body: some View {
        HStack(spacing: CSSpace.s) {
            switch picture {
            case .none: EmptyView()
            case .icon(let name): PaintedIcon(name: name)
            case .line(let name):
                CSIcon(name, size: 22)
                    .foregroundStyle(Color.csInk)
                    .frame(width: 42, height: 42)
                    .background(Color.csSecondaryFill, in: Circle())
            case .flag(let code): CountryFlag(code: code, size: 28).frame(width: 40, height: 40)
            }
            VStack(alignment: .leading, spacing: 2) {
                title.font(.csSubtitle).foregroundStyle(Color.csInk)
                if let detail { detail.font(.csCaption).foregroundStyle(Color.csInkMuted) }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: 0)
            endingView
        }
        .padding(.horizontal, CSSpace.m)
        .padding(.vertical, CSSpace.s)
        .frame(maxWidth: .infinity, minHeight: minHeight)
        .background(highlighted ? Color.csSecondaryPressed : .csBackground,
                    in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .cardOutline()
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var endingView: some View {
        switch ending {
        case .none: EmptyView()
        case .arrow: CSIcon(.chevron, size: 18).foregroundStyle(Color.csInkMuted)
        case .tick: CSIcon(.tick, size: 20).foregroundStyle(Color.csPrimary)
        case .busy: ProgressView()
        case .word(let word): Text(word).font(.csCaption).foregroundStyle(Color.csPrimary)
        }
    }
}

/// A painted icon on a peach circle. Decoration: the words next to it say what it is.
struct PaintedIcon: View {
    let name: String

    var body: some View {
        Image(decorative: name)
            .resizable()
            .scaledToFit()
            .frame(width: 27, height: 27)
            .frame(width: 42, height: 42)
            .background(Color.csSecondaryFill, in: Circle())
    }
}

/// A white card with a heading and a paragraph.
struct CardText: View {
    let title: LocalizedStringKey
    let text: LocalizedStringKey

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.csSubtitle)
                .foregroundStyle(Color.csInk)
                .accessibilityAddTraits(.isHeader)
            Text(text)
                .font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(CSSpace.m)
        .background(Color.csBackground, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
        .cardOutline()
    }
}

extension View {
    /// A thin edge, so a white card can still be seen where the backdrop is white too.
    func cardOutline() -> some View {
        overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(Color.csBorder, lineWidth: 1))
    }
}
