import SwiftUI

// One scrolling screen that shows every design-system piece, in light and dark mode.
// Run the app, or open this file and use Xcode's Preview canvas, to check the look
// against the Figma "Brand system" page.

struct DesignSystemPreview: View {
    @State private var city = ""
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: CSSpace.xxl) {
                header
                hero
                section("Glass and frozen") { glassSamples }
                section("Orangi") { orangi }
                section("Colour") { colours }
                section("Type") { typography }
                section("Buttons") { buttons }
                section("Air quality chips") { chips }
                section("Alert") {
                    AlertBanner(title: "Haze is unhealthy near you",
                                message: "Stay indoors, close windows and keep pets inside.")
                }
                section("Cards and country tags") { cardAndTags }
                section("Input") { input }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.vertical, CSSpace.xl)
        }
        .background(Color.csBackground)
    }

    // MARK: Sections

    private var header: some View {
        VStack(alignment: .leading, spacing: CSSpace.xs) {
            Text("Clear skies")
                .font(.csDisplay).csTightHeading()
                .foregroundStyle(Color.csInk)
            Text("Design system preview")
                .font(.csBody)
                .foregroundStyle(Color.csInkMuted)
        }
    }

    /// A taste of the globe screen: soft pastel scene, a waving Orangi, frosted labels and
    /// buttons floating on top, drifting clouds and sparkles, and one glowing pill button.
    private var hero: some View {
        ZStack {
            sceneBackground

            // Cute floating details
            FloatingDecor(systemImage: "cloud.fill", size: 34, delay: 0)
                .position(x: 70, y: 150)
            FloatingDecor(systemImage: "sparkle", size: 20, color: CSPalette.sun400, delay: 0.6)
                .position(x: 310, y: 130)
            FloatingDecor(systemImage: "heart.fill", size: 16, color: CSPalette.orangi400, delay: 1.1)
                .position(x: 290, y: 250)
            FloatingDecor(systemImage: "cloud.fill", size: 26, delay: 1.6)
                .position(x: 60, y: 300)

            OrangiView(pose: .front, mood: .waving, height: 250)
                .offset(y: 10)
        }
        .frame(height: 460)
        .overlay(alignment: .top) {
            HStack(spacing: CSSpace.xs) {
                CSFrozenLabel(text: "128 skies today", systemImage: "cloud.sun.fill")
                Spacer(minLength: 0)
                Button { } label: { Image(systemName: "list.bullet") }
                    .buttonStyle(CSGlassButtonStyle())
                    .accessibilityLabel("List view")
                Button { } label: { Image(systemName: "gearshape") }
                    .buttonStyle(CSGlassButtonStyle())
                    .accessibilityLabel("Settings")
            }
            .padding(CSSpace.s)
        }
        .overlay(alignment: .bottom) {
            Button { } label: {
                HStack(spacing: 10) { Image(systemName: "camera.fill"); Text("Post your sky") }
            }
            .buttonStyle(CSFloatingButtonStyle())
            .padding(.bottom, CSSpace.l)
        }
        .clipShape(RoundedRectangle(cornerRadius: 36, style: .continuous))
    }

    private var sceneBackground: some View {
        LinearGradient(
            colors: scheme == .dark
                ? [CSPalette.sky800.opacity(0.7), Color.csSurface]
                : [CSPalette.sky100, Color.csBackground, CSPalette.orangi100],
            startPoint: .top, endPoint: .bottom)
    }

    /// Frozen card and glass card sitting over a colourful strip so you can see the blur.
    private var glassSamples: some View {
        ZStack {
            sceneBackground
            Circle().fill(CSPalette.orangi400.opacity(0.7)).frame(width: 120).offset(x: -110, y: -40)
            Circle().fill(CSPalette.sky400.opacity(0.6)).frame(width: 140).offset(x: 120, y: 30)
            Circle().fill(CSPalette.leaf500.opacity(0.55)).frame(width: 90).offset(x: -30, y: 70)

            VStack(spacing: CSSpace.s) {
                CSGlassCard(frozen: true) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Frozen card").font(.csSubtitle)
                        Text("Frosted blur, an icy rim and tiny crystals.").font(.csBody)
                    }
                    .foregroundStyle(Color.csInk)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                HStack(spacing: CSSpace.xs) {
                    CSFrozenLabel(text: "Clear", systemImage: "sun.max.fill")
                    CSFrozenLabel(text: "Hazy", systemImage: "cloud.fog.fill")
                    CSGlassCard {
                        Text("Glass").font(.csButtonSmall).foregroundStyle(Color.csInk)
                    }
                }
            }
            .padding(CSSpace.m)
        }
        .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
    }

    private var orangi: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: CSSpace.l) {
                labelled("Hopeful") { OrangiView(pose: .front, mood: .hopeful, height: 130) }
                labelled("Waving") { OrangiView(pose: .front, mood: .waving, height: 130) }
                labelled("Happy") { OrangiView(pose: .hello, mood: .happy, height: 130) }
                labelled("Coughing") { OrangiView(pose: .sad, mood: .coughing, height: 130) }
                labelled("Side") { OrangiView(pose: .side, mood: .still, height: 130) }
                labelled("Back") { OrangiView(pose: .back, mood: .still, height: 130) }
            }
        }
    }

    private var colours: some View {
        let core: [(String, Color, Color)] = [
            ("Orangi", CSPalette.orangi500, .white),
            ("Primary", .csPrimary, .csPrimaryForeground),
            ("Sky blue", .csSecondary, .csBackground),
            ("Leaf", .csAccent, .csAccentForeground),
            ("Ember", .csAlert, .csAlertForeground),
        ]
        return VStack(alignment: .leading, spacing: CSSpace.s) {
            HStack(spacing: CSSpace.xs) {
                ForEach(core, id: \.0) { item in
                    Text(item.0)
                        .font(.system(.caption2, design: .rounded, weight: .bold))
                        .foregroundStyle(item.2)
                        .frame(maxWidth: .infinity, minHeight: 72, alignment: .bottomLeading)
                        .padding(6)
                        .background(item.1, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
            }
            HStack(spacing: CSSpace.xs) {
                ForEach([Color.csBackground, .csSurface, .csBorder, .csInkMuted, .csInk], id: \.self) { c in
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(c)
                        .frame(height: 36)
                        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(Color.csBorder, lineWidth: 1))
                }
            }
        }
    }

    private var typography: some View {
        VStack(alignment: .leading, spacing: CSSpace.s) {
            Text("The haze is back").font(.csHeadline).csTightHeading()
            Text("What to do when the air turns grey").font(.csTitle)
            Text("Check the air quality before you head out").font(.csSubtitle)
            Text("Keep windows closed, run an air purifier if you have one, and wear a well-fitted N95 mask outside.")
                .font(.csBody)
            Text("Posted 2 hours ago from Palangka Raya").font(.csCaption)
                .foregroundStyle(Color.csInkMuted)
        }
        .foregroundStyle(Color.csInk)
    }

    private var buttons: some View {
        VStack(alignment: .leading, spacing: CSSpace.s) {
            Button("Post your sky") {}.buttonStyle(CSButtonStyle(kind: .primary, fullWidth: true))
            HStack {
                Button("Make your frame") {}.buttonStyle(.csSecondary)
                Button("Share update") {}.buttonStyle(.csOutline)
            }
            HStack {
                Button("Plant a tree") {}.buttonStyle(.csLeaf)
                Button("Report a fire") {}.buttonStyle(.csEmber)
            }
            Button("Read more") {}.buttonStyle(.csText)
            Button("Disabled") {}.buttonStyle(.csPrimary).disabled(true)
            HStack(spacing: CSSpace.s) {
                Button { } label: {
                    HStack(spacing: 10) { Text("Make your frame"); Image(systemName: "arrow.right") }
                }
                .buttonStyle(.csPrimary)
                Button("Sign") {}.buttonStyle(CSButtonStyle(kind: .primary, size: .small))
            }
            HStack(spacing: CSSpace.s) {
                Button { } label: { Image(systemName: "square.and.arrow.up") }
                    .buttonStyle(CSIconButtonStyle())
                    .accessibilityLabel("Share")
                Button { } label: { Image(systemName: "plus") }
                    .buttonStyle(CSIconButtonStyle(outlined: true, diameter: 44))
                    .accessibilityLabel("Add")
                Button { } label: { Image(systemName: "gearshape") }
                    .buttonStyle(CSGlassButtonStyle())
                    .accessibilityLabel("Settings")
            }
        }
    }

    private var chips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(AirQualityLevel.allCases, id: \.self) { AirQualityChip(level: $0) }
            }
        }
    }

    private var cardAndTags: some View {
        VStack(alignment: .leading, spacing: CSSpace.m) {
            VStack(alignment: .leading, spacing: 6) {
                RoundedRectangle(cornerRadius: CSRadius.inner, style: .continuous)
                    .fill(LinearGradient(colors: [Color(red: 0.66, green: 0.63, blue: 0.59),
                                                  Color(red: 0.85, green: 0.76, blue: 0.65)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(height: 160)
                    .overlay(alignment: .bottomLeading) {
                        AirQualityChip(level: .unhealthy, text: "AQI 186 · Unhealthy").padding(12)
                    }
                HStack(spacing: 8) {
                    CountryFlag(code: "ID", size: 22)
                    Text("Palangka Raya, Indonesia")
                        .font(.system(.body, design: .rounded, weight: .bold))
                }
                .padding(.top, 8)
                Text("Can't see the buildings across the street. Schools closed today.")
                    .font(.system(.subheadline, design: .rounded, weight: .medium))
                Text("Community report · 2 hours ago")
                    .font(.csCaption).foregroundStyle(Color.csInkMuted)
            }
            .foregroundStyle(Color.csInk)
            .csCard(radius: CSRadius.cardLarge)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    CountryTag(code: "ID"); CountryTag(code: "MY"); CountryTag(code: "SG")
                    CountryTag(code: "BR"); CountryTag(code: "PS"); CountryTag(code: "CA", compact: true)
                }
            }
        }
    }

    private var input: some View {
        VStack(alignment: .leading, spacing: CSSpace.xs) {
            Text("Your city").font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(Color.csInk)
            TextField("Pekanbaru, Riau", text: $city)
                .font(.csBody)
                .padding(.horizontal, 20)
                .frame(height: 56)
                .background(Color.csBackground, in: RoundedRectangle(cornerRadius: CSRadius.input, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: CSRadius.input, style: .continuous)
                    .strokeBorder(Color.csBorder, lineWidth: 2))
            Text("City level only, we never ask for your address.")
                .font(.csCaption).foregroundStyle(Color.csInkMuted)
        }
    }

    // MARK: Helpers

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: CSSpace.s) {
            Text(title).font(.csTitle).foregroundStyle(Color.csInk)
            content()
        }
    }

    private func labelled<Content: View>(_ text: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 6) {
            content()
            Text(text).font(.csCaption).foregroundStyle(Color.csInkMuted)
        }
    }
}

#Preview("Light") { DesignSystemPreview() }
#Preview("Dark") { DesignSystemPreview().preferredColorScheme(.dark) }
