import Foundation

// Which question the "..." button is asking, and about which sky.
// The sky is kept from the moment "..." is tapped, so Report and Block can never end up on another
// person's post, even if the screen behind has moved on.

struct SafetyFlow {
    enum Step { case menu, switching, report, block }

    private(set) var sky: Sky?
    private(set) var step: Step?

    /// True from tapping "..." until everything is closed again. Stories pause while it is.
    var isBusy: Bool { step != nil }

    mutating func open(_ sky: Sky) {
        self.sky = sky
        step = .menu
    }

    /// Report or Block was picked. The menu slides away first, then `show` opens the next question.
    mutating func leaveMenu(for sky: Sky) {
        self.sky = sky
        step = .switching
    }

    mutating func show(_ next: Step) {
        if step == .switching { step = next }
    }

    /// iOS says a question went away. Ignored when we have already moved on to the next one.
    mutating func close(_ closed: Step) {
        if step == closed { step = nil }
    }
}
