import Foundation

/// One attempt at a level: the position, the swipe counter and the rules for
/// taking a swipe back. Whether a paid undo or hint is allowed (rewarded ad)
/// is decided outside the model.
public struct GameSession: Sendable {
    public enum Status: Hashable, Sendable {
        case playing, won, failed
    }

    public let level: Level
    public private(set) var state: GameState
    public private(set) var swipes = 0
    public private(set) var status: Status = .playing
    /// The first undo of a level is free. Restarting does not bring it back.
    public private(set) var freeUndoUsed = false
    private var beforeFailure: GameState?

    public init(level: Level) {
        self.level = level
        self.state = GameState(level: level)
    }

    /// Tilts the tray. Returns nil when the level is over or nothing moved;
    /// a swipe that moves nothing does not count.
    @discardableResult
    public mutating func swipe(_ direction: Direction) -> MoveResult? {
        guard status == .playing else { return nil }
        let result = Rules.apply(direction, to: state, in: level)
        guard result.changed else { return nil }
        if result.outcome == .failed { beforeFailure = state }
        state = result.state
        swipes += 1
        switch result.outcome {
        case .playing: status = .playing
        case .won: status = .won
        case .failed: status = .failed
        }
        return result
    }

    /// Only after a failure can the player take one swipe back.
    public var canUndo: Bool {
        status == .failed && beforeFailure != nil
    }

    public var undoIsFree: Bool {
        !freeUndoUsed
    }

    /// Takes the failed swipe back; it no longer counts. Pass `paid: true`
    /// once the player has earned an extra undo.
    @discardableResult
    public mutating func undo(paid: Bool = false) -> Bool {
        guard canUndo, let previous = beforeFailure, paid || undoIsFree else { return false }
        if !paid { freeUndoUsed = true }
        state = previous
        swipes -= 1
        status = .playing
        beforeFailure = nil
        return true
    }

    /// Starting over is always allowed.
    public mutating func restart() {
        state = GameState(level: level)
        swipes = 0
        status = .playing
        beforeFailure = nil
    }

    /// The stars earned, once the level is won.
    public var stars: Int? {
        status == .won ? Rules.stars(swipes: swipes, par: level.par) : nil
    }

    /// The best next swipe from the current position.
    public func hint() -> Direction? {
        status == .playing ? Solver.hint(for: level, from: state) : nil
    }
}
