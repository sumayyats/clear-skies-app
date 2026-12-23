import Foundation

// Where a story is: which sky, and how much of its 4 seconds has played.

struct StoryPosition: Equatable {
    let count: Int
    private(set) var index: Int
    private(set) var progress = 0.0       // 0 to 1, the bar at the top

    static let secondsPerSky = 4.0

    init(count: Int, start: Int) {
        self.count = count
        index = min(max(0, start), max(0, count - 1))
    }

    /// Lets time pass. True when this sky has been shown long enough.
    mutating func play(for seconds: Double) -> Bool {
        progress = min(1, progress + seconds / Self.secondsPerSky)
        return progress >= 1
    }

    /// False when this was the last sky.
    mutating func next() -> Bool {
        guard index + 1 < count else { return false }
        index += 1
        progress = 0
        return true
    }

    /// Starts this sky again, or goes to the one before if it had only just started (or nothing plays by itself).
    mutating func back(autoplays: Bool) {
        if index > 0, !autoplays || progress <= 0.15 { index -= 1 }
        progress = 0
    }
}
