import SwiftUI

// The two page shapes used in Settings and Your letters.

/// A first page: big title on the left and a round X at the bottom (Figma 11, 12 and 13).
struct SheetPage<Content: View>: View {
    let title: LocalizedStringKey
    var subtitle: LocalizedStringKey?
    let onClose: () -> Void
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.l) {
                VStack(alignment: .leading, spacing: CSSpace.xs) {
                    Text(title)
                        .font(.csTitle).csTightHeading()
                        .foregroundStyle(Color.csInk)
                        .accessibilityAddTraits(.isHeader)
                    if let subtitle {
                        Text(subtitle).font(.csCaption).foregroundStyle(Color.csInkMuted)
                    }
                }
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, CSSpace.m)
            .padding(.top, CSSpace.xxl)
            .padding(.bottom, 90)          // room for the round close button
        }
        .background { SceneBackground() }
        .overlay(alignment: .bottom) {
            SheetRoundButton(icon: .close, label: "Close", diameter: 54, action: onClose)
                .padding(.bottom, CSSpace.xs)
        }
        .toolbar(.hidden, for: .navigationBar)
        .followsTheme()
    }
}

/// A page you open from there: the system's back button and title, then cards (Figma 15 to 18).
struct CardPage<Content: View>: View {
    let title: LocalizedStringKey
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.s) { content }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(CSSpace.m)
        }
        .scrollDismissesKeyboard(.interactively)
        .background { SceneBackground() }
        .roundedTitle(Text(title))
        .toolbar(.visible, for: .navigationBar)
        .followsTheme()
    }
}

extension View {
    /// The small title at the top of a page, in SF Pro Rounded like the rest of the app.
    /// iOS writes its own titles in plain SF Pro, so we put our own words in the same place.
    func roundedTitle(_ title: Text) -> some View {
        self
            .navigationTitle(title)                 // iOS still needs it, for the back button's menu
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    title.font(.csSubtitle)          // 20 semibold in Figma
                        .foregroundStyle(Color.csInk)
                        .lineLimit(1).minimumScaleFactor(0.7)
                        .accessibilityAddTraits(.isHeader)
                }
            }
    }
}
