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
    @State private var thanks: String?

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
        .onChange(of: showReport || showBlock || thanks != nil) { _, busy in isBusy.wrappedValue = busy }
        .confirmationDialog("Why are you reporting this?", isPresented: $showReport, titleVisibility: .visible) {
            ForEach(ReportReason.allCases) { reason in
                Button(reason.title) { Task { await report(reason) } }
            }
            Button("Cancel", role: .cancel) {}
        }
        .confirmationDialog("Hide everything from this person?", isPresented: $showBlock, titleVisibility: .visible) {
            Button("Block", role: .destructive) {
                Task {
                    await env.skies.block(authorID: sky.authorId)
                    onBlocked()
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You won't see their skies on this phone. They won't be told.")
        }
        .alert(thanks ?? "", isPresented: Binding(get: { thanks != nil }, set: { if !$0 { thanks = nil } })) {
            Button("OK") {}
        }
    }

    private func report(_ reason: ReportReason) async {
        do {
            try await env.skies.report(skyID: sky.id, reason: reason.title)
            thanks = String(localized: "Thanks for telling us. We'll take a look.")
        } catch {
            thanks = error.localizedDescription
        }
    }
}
