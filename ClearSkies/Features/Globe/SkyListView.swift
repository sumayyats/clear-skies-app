import SwiftUI

// The same skies as a list, newest first (Figma "10 List view"). Open it with the list button.
// It is also the easier way in with VoiceOver, and the fallback on slow phones.

struct SkyListView: View {
    var skies: [Sky]                    // newest first
    var problem: LocalizedStringKey?    // the skies couldn't be loaded
    var onRetry: () -> Void = {}
    var onSelect: (Int) -> Void         // which row was tapped
    var onClose: () -> Void

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 10) {
                Text("Latest skies")
                    .font(.csTitle).csTightHeading()
                    .foregroundStyle(Color.csInk)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, CSSpace.xxs)
                if let problem {
                    LoadProblemPill(text: problem, onRetry: onRetry)
                } else if skies.isEmpty {
                    Text("No skies here yet").font(.csBody).foregroundStyle(Color.csInkMuted)
                }
                ForEach(Array(skies.enumerated()), id: \.element.id) { index, sky in
                    Button { onSelect(index) } label: { SkyRow(sky: sky) }
                        .buttonStyle(PressableStyle())
                }
            }
            .padding(.horizontal, CSSpace.m)
            .padding(.top, CSSpace.m)
            .padding(.bottom, 90)      // room for the round close button
        }
        .overlay(alignment: .bottom) {
            SheetRoundButton(icon: .close, label: "Show globe", diameter: 54, action: onClose)
                .padding(.bottom, CSSpace.xs)
        }
    }
}
