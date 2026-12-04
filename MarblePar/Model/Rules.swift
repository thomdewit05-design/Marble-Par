import Foundation

/// How one marble's roll ended during a swipe. The scene uses this to pick the
/// animation and the sound.
public enum RollEnd: Hashable, Sendable {
    /// Stopped against the rim of the tray or a wall block.
    case wall
    /// Stopped against a resting marble (index into `Level.marbles`).
    case marble(Int)
    /// Dropped into the cup of its own colour.
    case cup
    /// Dropped into a cup of another colour: the attempt has failed.
    case wrongCup
    /// Dropped into a hole: the attempt has failed.
    case hole
}

/// The path of one marble during a swipe.
public struct MarbleRoll: Hashable, Sendable {
    /// Index into `Level.marbles`.
    public var marble: Int
    public var from: Cell
    /// The square where the marble came to rest or dropped.
    public var to: Cell
    public var end: RollEnd

    public var distance: Int {
        abs(to.x - from.x) + abs(to.y - from.y)
    }
}

public enum MoveOutcome: Hashable, Sendable {
    case playing, won, failed
}

public struct MoveResult: Hashable, Sendable {
    public var direction: Direction
    public var state: GameState
    /// One entry per marble that was on the board, in processing order:
    /// the marble closest to the side they roll to comes first.
    public var rolls: [MarbleRoll]
    public var outcome: MoveOutcome

    /// False when no marble moved at all. Such a swipe does not count.
    public var changed: Bool {
        rolls.contains { $0.distance > 0 }
    }
}

/// The rules of the game. There is no physics: one swipe maps a position on
/// the grid straight to the next position.
public enum Rules {

    private enum Tile {
        case floor, wall, hole
        case cup(MarbleColor)
    }

    private static func tiles(of level: Level) -> [Tile] {
        var tiles = [Tile](repeating: .floor, count: level.width * level.height)
        for cell in level.walls { tiles[cell.y * level.width + cell.x] = .wall }
        for cell in level.holes { tiles[cell.y * level.width + cell.x] = .hole }
        for cup in level.cups { tiles[cup.cell.y * level.width + cup.cell.x] = .cup(cup.color) }
        return tiles
    }

    /// Tilts the tray: every marble rolls in `direction` until it meets the
    /// rim, a wall block or a resting marble, or drops into a cup or a hole.
    public static func apply(_ direction: Direction, to state: GameState, in level: Level) -> MoveResult {
        let tiles = tiles(of: level)
        var next = state
        var occupied: [Cell: Int] = [:]
        var order: [(index: Int, cell: Cell)] = []
        for (index, status) in state.marbles.enumerated() {
            if case .onBoard(let cell) = status {
                occupied[cell] = index
                order.append((index, cell))
            }
        }

        // Front marbles first, so the ones behind line up neatly against them.
        order.sort { a, b in
            let pa = a.cell.x * direction.dx + a.cell.y * direction.dy
            let pb = b.cell.x * direction.dx + b.cell.y * direction.dy
            return pa != pb ? pa > pb : a.index < b.index
        }

        var rolls: [MarbleRoll] = []
        for (index, start) in order {
            let color = level.marbles[index].color
            occupied[start] = nil
            var cell = start
            var end = RollEnd.wall
            var status = MarbleStatus.onBoard(start)

            roll: while true {
                let ahead = cell.moved(direction)
                guard level.contains(ahead) else { break }
                if let blocker = occupied[ahead] {
                    end = .marble(blocker)
                    break
                }
                switch tiles[ahead.y * level.width + ahead.x] {
                case .wall:
                    break roll
                case .floor:
                    cell = ahead
                case .hole:
                    cell = ahead
                    end = .hole
                    status = .lost
                    break roll
                case .cup(let cupColor):
                    cell = ahead
                    if cupColor == color {
                        end = .cup
                        status = .inCup
                        break roll
                    }
                    if isClosed(cupColor, in: next, level: level) {
                        continue // a closed cup is just floor
                    }
                    end = .wrongCup
                    status = .lost
                    break roll
                }
            }

            if case .onBoard = status {
                status = .onBoard(cell)
                occupied[cell] = index
            }
            next.marbles[index] = status
            rolls.append(MarbleRoll(marble: index, from: start, to: cell, end: end))
        }

        let outcome: MoveOutcome = next.isFailed ? .failed : (next.isWon ? .won : .playing)
        return MoveResult(direction: direction, state: next, rolls: rolls, outcome: outcome)
    }

    private static func isClosed(_ color: MarbleColor, in state: GameState, level: Level) -> Bool {
        guard let index = level.marbles.firstIndex(where: { $0.color == color }) else { return false }
        return state.marbles[index] == .inCup
    }

    /// Three stars for par, two for one or two swipes more, one for the rest.
    public static func stars(swipes: Int, par: Int) -> Int {
        if swipes <= par { return 3 }
        if swipes <= par + 2 { return 2 }
        return 1
    }
}
