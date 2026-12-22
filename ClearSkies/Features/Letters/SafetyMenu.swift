import SwiftUI

// The "..." menu with Report and Block. Every story and every letter has it (App Review requires this).

struct SafetyMenu<Label: View>: View {
    let sky: Sky
    /// True while a question or a thank-you is open, so stories can pause.
    var isBusy: Binding<Bool> = .constant(false)
    /// Called after the person was blocked.
    var onBlocked: () -> Void
    @ViewBuilder var label: Label

    @Environment(AppEnvironment.self) private var env
    @State private var showReport = false
    @State private var showBlock = false
    @State private var didBlock = false

    var body: some View {
        Menu {
            Button { showReport = true } label: { SwiftUI.Label("Report", systemImage: "flag") }
            Button(role: .destructive) { showBlock = true } label: {
                SwiftUI.Label("Block this person", systemImage: "hand.raised")
            }
        } label: {
            label
        }
        .accessibilityLabel("More options")
        .onChange(of: showReport || showBlock) { _, busy in isBusy.wrappedValue = busy }
        .sheet(isPresented: $showReport, onDismiss: { if didBlock { onBlocked() } }) {
            ReportSheet(sky: sky) {
                didBlock = true            // `onBlocked` waits until the sheet is gone
                Task { await block() }
            }
        }
        .confirmationDialog("Hide everything from this person?", isPresented: $showBlock, titleVisibility: .visible) {
            Button("Block", role: .destructive) {
                Task {
                    await block()
                    onBlocked()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You won't see their skies on this phone. They won't be told.")
        }
    }

    private func block() async {
        env.blocks.remember(city: sky.city, for: sky.authorId)     // so Settings can say "Posted from London"
        await env.skies.block(authorID: sky.authorId)
    }
}
