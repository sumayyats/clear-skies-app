import SwiftUI

// The + and − in one tall pill, with the list button under it. The globe and the map both use it.

struct ZoomControls: View {
    var canZoomIn = true
    var canZoomOut = true
    var onZoomIn: () -> Void
    var onZoomOut: () -> Void
    var onList: () -> Void

    var body: some View {
        VStack(spacing: CSSpace.m) {
            VStack(spacing: 0) {
                button(.plus, "Zoom in", action: onZoomIn).disabled(!canZoomIn)
                Rectangle().fill(Color.csBorder).frame(width: 28, height: 1)
                button(.minus, "Zoom out", action: onZoomOut).disabled(!canZoomOut)
            }
            .homeSurface(in: Capsule())

            button(.list, "Show list", action: onList)
                .homeSurface(in: Capsule())
        }
        .environment(\.colorScheme, .light)      // these stay light in every theme, as in Figma
    }

    private func button(_ icon: CSIcon.Name, _ label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            CSIcon(icon)
                .foregroundStyle(Color.csInk)
                .frame(width: 50, height: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(label)
    }
}
