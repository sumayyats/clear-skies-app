import SwiftUI

// The bottom of Home: the "Post your sky" button, and under it a slim bar with the search and the filter.

struct HomeBottomBar: View {
    @Binding var filter: GlobeFilter
    var countries: [String]             // countries with at least one sky, for the filter
    var onPost: () -> Void
    var onSearch: () -> Void

    @Environment(\.globeTheme) private var theme

    var body: some View {
        VStack(spacing: 15) {
            postButton
            dock
        }
        .padding(.bottom, CSSpace.xxs)
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)      // bigger would cover the globe
    }

    private var postButton: some View {
        Button(action: onPost) {
            HStack(spacing: 10) {
                CSIcon(.camera, size: 22)
                Text("Post your sky").font(.csButton)
            }
            .foregroundStyle(theme.onAccent)
            .padding(.horizontal, CSSpace.l)
            .frame(minWidth: 184, minHeight: 56)
            .background(theme.accent, in: Capsule())
            .shadow(color: Color(csHex: 0x8F3E14).opacity(0.35), radius: 10, y: 8)
            .contentShape(Capsule())
        }
        .buttonStyle(PressableStyle())
    }

    /// Grab handle, search field and filter. Tap the field, or swipe the bar up, to search.
    private var dock: some View {
        VStack(spacing: 7) {
            Capsule()
                .fill(Color.csInkMuted.opacity(0.45))
                .frame(width: 36, height: 4)
                .accessibilityHidden(true)
            HStack(spacing: CSSpace.xs) {
                Button(action: onSearch) {
                    HStack(spacing: CSSpace.xs) {
                        CSIcon(.search).foregroundStyle(Color.csInk)
                        Text("Search a city").font(.csBody).foregroundStyle(Color.csInkMuted)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 46)
                    .background(Color.csBackground, in: Capsule())
                    .overlay(Capsule().strokeBorder(Color.csBorder, lineWidth: 1.5))
                    .contentShape(Capsule())
                }
                .buttonStyle(PressableStyle())
                .accessibilityLabel("Search a city")
                .accessibilityHint("Opens the city you pick")

                filterMenu
            }
        }
        .padding(.top, 8)
        .padding(.horizontal, 10)
        .padding(.bottom, 12)
        .homeSurface(in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        .padding(.horizontal, 28)
        .gesture(DragGesture(minimumDistance: 12).onEnded { if $0.translation.height < -20 { onSearch() } })
        .environment(\.colorScheme, .light)      // stays light in every theme, as in Figma
    }

    private var filterMenu: some View {
        Menu {
            Picker("Time", selection: $filter.window) {
                ForEach(GlobeFilter.Window.allCases) { Text($0.title).tag($0) }
            }
            Picker("Country", selection: $filter.country) {
                Text("All countries").tag(String?.none)
                ForEach(countries, id: \.self) { code in
                    Text(CountryFlag.name(for: code)).tag(Optional(code))
                }
            }
            if !filter.isDefault {
                Button("Reset filters") { filter = GlobeFilter() }
            }
        } label: {
            // Filled orange while a filter is on, so you notice some skies are hidden.
            CSIcon(.filter)
                .foregroundStyle(filter.isDefault ? Color.csInk : Color.white)
                .frame(width: 44, height: 44)
                .background(filter.isDefault ? Color.csBackground : GlobeTheme.ring, in: Circle())
                .overlay(Circle().strokeBorder(Color.csBorder, lineWidth: 1.5))
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .accessibilityLabel("Filter skies")
        .accessibilityValue(filter.window.title)
    }
}
