import Foundation

/// Where one marble is right now.
public enum MarbleStatus: Hashable, Sendable {
    case onBoard(Cell)
    /// Resting in the cup of its own colour. That cup is closed.
    case inCup
    /// Fell into a hole or into a cup of another colour.
    case lost
}

/// A position in the game: the place of every marble. Which cups are closed
/// follows from it, because a cup closes exactly when its own marble sinks.
/// Marbles are in the same order as `Level.marbles`.
public struct GameState: Hashable, Sendable {
    public var marbles: [MarbleStatus]

    public init(marbles: [MarbleStatus]) {
        self.marbles = marbles
    }

    public init(level: Level) {
        self.marbles = level.marbles.map { .onBoard($0.cell) }
    }

    public var isWon: Bool {
        marbles.allSatisfy { $0 == .inCup }
    }

    public var isFailed: Bool {
        marbles.contains(.lost)
    }
}
