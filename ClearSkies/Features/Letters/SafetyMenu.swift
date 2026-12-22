import SwiftUI

// The "..." button with Report and Block. Every story and every letter has it (App Review requires this).
// It opens iOS's own list of choices and not a `Menu`, because a Menu doesn't tell us when it is open,
// and stories have to stand still from the first tap. Which sky it is about: see SafetyFlow.

struct SafetyMenu<Label: View>: View {
    let sky: Sky
    /// True while anything is open here, so stories can pause.
    var isBusy: Binding<Bool> = .constant(false)
    /// Called after the person was blocked.
    var onBlocked: () -> Void
    @ViewBuilder var label: Label

    @Environment(AppEnvironment.self) private var env
    @State private var flow = SafetyFlow()
    @State private var didBlock = false

    var body: some View {
        Button { flow.open(sky) } label: { label }
            .buttonStyle(PressableStyle())
            .accessibilityLabel("More options")
            .onChange(of: flow.isBusy) { _, busy in isBusy.wrappedValue = busy }
            .confirmationDialog("More options", isPresented: isShowing(.menu), presenting: flow.sky) { sky in
                Button("Report") { pick(.report, sky) }
                Button("Block this person", role: .destructive) { pick(.block, sky) }
                Button("Cancel", role: .cancel) {}
            }
            .confirmationDialog("Hide everything from this person?", isPresented: isShowing(.block),
                                titleVisibility: .visible, presenting: flow.sky) { sky in
                Button("Block", role: .destructive) {
                    Task {
                        await block(sky)
                        onBlocked()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("You won't see their skies on this phone. They won't be told.")
            }
            .sheet(item: reported, onDismiss: { if didBlock { onBlocked() } }) { sky in
                ReportSheet(sky: sky) {
                    didBlock = true            // `onBlocked` waits until the sheet is gone
                    Task { await block(sky) }
                }
            }
    }

    private func isShowing(_ step: SafetyFlow.Step) -> Binding<Bool> {
        Binding(get: { flow.step == step }, set: { if !$0 { flow.close(step) } })
    }

    private var reported: Binding<Sky?> {
        Binding(get: { flow.step == .report ? flow.sky : nil }, set: { if $0 == nil { flow.close(.report) } })
    }

    /// iOS shows one thing at a time, so the choices slide away before the next question opens.
    private func pick(_ next: SafetyFlow.Step, _ sky: Sky) {
        flow.leaveMenu(for: sky)
        Task {
            try? await Task.sleep(for: .seconds(0.4))
            flow.show(next)
        }
    }

    private func block(_ sky: Sky) async {
        await env.skies.block(authorID: sky.authorId)
    }
}
