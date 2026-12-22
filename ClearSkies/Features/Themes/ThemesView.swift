import SwiftUI

// Themes (Figma 13): four cards, each with its own little globe and backdrop. Tap one to use it.
// Under them, a small row to follow the phone's light and dark mode instead.

struct ThemesView: View {
    @Environment(AppEnvironment.self) private var env
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        SheetPage(title: "Themes", subtitle: "Choose how your globe looks", onClose: { dismiss() }) {
            LazyVGrid(columns: columns, spacing: CSSpace.s) {
                ForEach(GlobeTheme.allCases) { theme in
                    Button { env.themes.select(theme) } label: {
                        ThemeCard(theme: theme, isSelected: env.themes.choice == theme)
                    }
                    .buttonStyle(PressableStyle())
                }
            }
            // The default: Clear Day in light mode, Night in dark mode.
            Button { env.themes.useAutomatic() } label: {
                CardRow(title: Text("Match my phone"), detail: Text("Clear Day in light mode, Night in dark mode."),
                        ending: env.themes.isAutomatic ? .tick : .none)
            }
            .buttonStyle(PressableStyle())
            .accessibilityAddTraits(env.themes.isAutomatic ? .isSelected : [])
        }
        .sensoryFeedback(.selection, trigger: env.themes.choice)
    }

    /// Two cards next to each other, or one per line when the text is very large.
    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: CSSpace.s), count: textSize.isAccessibilitySize ? 1 : 2)
    }
}

struct ThemeCard: View {
    let theme: GlobeTheme
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 0) {
            Image(decorative: theme.previewName)
                .resizable()
                .frame(width: 130, height: 130)
                .padding(.bottom, CSSpace.s)
            Text(theme.title)
                .font(.csSubtitle)
                .foregroundStyle(theme.isDark ? .white : Color(csHex: 0x2B1A10))
            Text(theme.tagline)
                .font(.csCaption)
                .foregroundStyle(Color(csHex: theme.isDark ? 0xC9D2F0 : 0x5C3A24))
            Spacer(minLength: CSSpace.xs)
            if isSelected {
                Text("Selected")
                    .font(.csCaption)
                    // A little darker than in Figma, so the small word is easy to read on peach.
                    .foregroundStyle(Color(csHex: theme.isDark ? 0xF5B942 : 0x8E3B12))
            }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, CSSpace.s)
        .padding(.vertical, 17)
        .frame(maxWidth: .infinity, minHeight: 250, maxHeight: .infinity, alignment: .top)
        .background(LinearGradient(colors: theme.backdrop ?? [Color(csHex: 0xDCEBF6), .white, Color(csHex: 0xFBE3CA)],
                                   startPoint: .top, endPoint: .bottom))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
            .strokeBorder(isSelected ? GlobeTheme.ring : Color(csHex: 0xE8DCCB), lineWidth: isSelected ? 3 : 1))
        .contentShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    NavigationStack { ThemesView() }.environment(AppEnvironment.make())
}
