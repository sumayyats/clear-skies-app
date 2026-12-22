import SwiftUI

// The Themes screen (opened from Settings): one big card per theme. Each card shows the globe in
// that look on its own backdrop, a name, a one-line description and a Select button.

struct ThemesView: View {
    @Environment(AppEnvironment.self) private var env

    var body: some View {
        ScrollView {
            LazyVStack(spacing: CSSpace.m) {
                AutomaticThemeCard(isSelected: env.themes.isAutomatic) { env.themes.useAutomatic() }
                ForEach(GlobeTheme.allCases) { theme in
                    ThemeCard(theme: theme, isSelected: env.themes.choice == theme) {
                        env.themes.select(theme)
                    }
                }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.vertical, CSSpace.s)
        }
        .background(Color.csBackground)
        .navigationTitle("Themes")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: env.themes.choice)
    }
}

/// "Match my phone": Clear Day in light mode, Night in dark mode. This is the default.
struct AutomaticThemeCard: View {
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        VStack(spacing: CSSpace.s) {
            HStack(spacing: CSSpace.s) {
                // The two looks it switches between, side by side.
                ForEach([GlobeTheme.clearDay, .night]) { theme in
                    Image(theme.textureName)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 72, height: 72)
                        .clipShape(Circle())
                        .overlay(Circle().strokeBorder(Color.csRim, lineWidth: 1.5))
                }
            }
            .accessibilityHidden(true)

            VStack(spacing: 4) {
                Text("Match my phone")
                    .font(.csSubtitle)
                    .foregroundStyle(Color.csInk)
                Text("Clear Day in light mode, Night in dark mode. It follows your phone's setting.")
                    .font(.csBody)
                    .foregroundStyle(Color.csInkMuted)
                    .multilineTextAlignment(.center)
            }

            Button(action: onSelect) {
                if isSelected {
                    Label("Selected", systemImage: "checkmark.circle.fill")
                } else {
                    Text("Select")
                }
            }
            .buttonStyle(CSButtonStyle(kind: isSelected ? .secondary : .primary, fullWidth: true))
            .disabled(isSelected)
            .accessibilityLabel(isSelected ? "Match my phone, selected" : "Select match my phone")
        }
        .padding(CSSpace.s)
        .background(Color.csSurface, in: RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous)
            .strokeBorder(isSelected ? Color.csPrimary : .clear, lineWidth: 2))
        .accessibilityElement(children: .contain)
    }
}

struct ThemeCard: View {
    let theme: GlobeTheme
    let isSelected: Bool
    let onSelect: () -> Void

    var body: some View {
        VStack(spacing: CSSpace.s) {
            ThemeGlobePreview(theme: theme)
                .frame(height: 210)
                .frame(maxWidth: .infinity)
                .background(backdrop, in: RoundedRectangle(cornerRadius: CSRadius.inner, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: CSRadius.inner, style: .continuous))
                .accessibilityHidden(true)

            VStack(spacing: 4) {
                Text(theme.title)
                    .font(.csSubtitle)
                    .foregroundStyle(Color.csInk)
                Text(theme.tagline)
                    .font(.csBody)
                    .foregroundStyle(Color.csInkMuted)
                    .multilineTextAlignment(.center)
            }

            Button(action: onSelect) {
                if isSelected {
                    Label("Selected", systemImage: "checkmark.circle.fill")
                } else {
                    Text("Select")
                }
            }
            .buttonStyle(CSButtonStyle(kind: isSelected ? .secondary : .primary, fullWidth: true))
            .disabled(isSelected)
            .accessibilityLabel(isSelected ? "\(theme.spokenName), selected" : "Select \(theme.spokenName)")
        }
        .padding(CSSpace.s)
        .background(Color.csSurface, in: RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: CSRadius.card, style: .continuous)
            .strokeBorder(isSelected ? Color.csPrimary : .clear, lineWidth: 2))
        .accessibilityElement(children: .contain)
    }

    private var backdrop: LinearGradient {
        LinearGradient(colors: theme.backdrop ?? [CSPalette.sky100, CSPalette.orangi100],
                       startPoint: .top, endPoint: .bottom)
    }
}

/// A little globe in the theme's look: a round crop of the texture around Southeast Asia, with soft shading.
struct ThemeGlobePreview: View {
    let theme: GlobeTheme
    private let diameter: CGFloat = 170

    var body: some View {
        // The texture is a flat world map (2:1). Showing a wide slice around Borneo, in a circle,
        // reads as a globe at this size.
        Image(theme.textureName)
            .resizable()
            .interpolation(.high)
            .frame(width: diameter * 3.4, height: diameter * 1.7)
            .offset(x: -diameter * 3.4 * 0.317)          // Borneo (longitude 114°) to the middle
            .frame(width: diameter, height: diameter)
            .clipShape(Circle())
            .overlay(
                Circle().fill(RadialGradient(colors: [.clear, .black.opacity(0.18)],
                                             center: UnitPoint(x: 0.4, y: 0.35), startRadius: diameter * 0.3, endRadius: diameter * 0.62)))
            .overlay(
                Circle().fill(RadialGradient(colors: [.white.opacity(0.35), .clear],
                                             center: UnitPoint(x: 0.3, y: 0.25), startRadius: 0, endRadius: diameter * 0.5)))
            .overlay(alignment: .center) {
                // A sample pin so you can see it stays readable in this theme.
                Circle().fill(SkyCondition.fire.color).frame(width: 16, height: 16)
                    .overlay(Circle().strokeBorder(.white, lineWidth: 2.5))
                    .shadow(color: .black.opacity(0.3), radius: 3, y: 2)
                    .offset(x: 6, y: 8)
            }
            .shadow(color: .black.opacity(0.18), radius: 14, y: 8)
    }
}

#Preview {
    NavigationStack { ThemesView() }.environment(AppEnvironment.make())
}
