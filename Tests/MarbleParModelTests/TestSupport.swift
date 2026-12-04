import XCTest
@testable import MarbleParModel

/// Builds a level from a drawing, one string per row.
/// `.` floor, `#` wall block, `O` hole, lowercase letter = marble,
/// uppercase letter = cup (r/b/y/g/p for red, blue, yellow, green, purple).
func makeLevel(_ rows: [String], par: Int = 0) -> Level {
    let letters: [Character: MarbleColor] = ["r": .red, "b": .blue, "y": .yellow, "g": .green, "p": .purple]
    var level = Level(width: rows[0].count, height: rows.count, cups: [], marbles: [], par: par)
    for (y, row) in rows.enumerated() {
        precondition(row.count == level.width)
        for (x, character) in row.enumerated() {
            let cell = Cell(x: x, y: y)
            switch character {
            case ".": break
            case "#": level.walls.append(cell)
            case "O": level.holes.append(cell)
            default:
                let lower = Character(character.lowercased())
                guard let color = letters[lower] else { preconditionFailure("unknown tile \(character)") }
                if character.isLowercase {
                    level.marbles.append(Marble(color: color, cell: cell))
                } else {
                    level.cups.append(Cup(color: color, cell: cell))
                }
            }
        }
    }
    level.marbles.sort { MarbleColor.allCases.firstIndex(of: $0.color)! < MarbleColor.allCases.firstIndex(of: $1.color)! }
    level.cups.sort { MarbleColor.allCases.firstIndex(of: $0.color)! < MarbleColor.allCases.firstIndex(of: $1.color)! }
    precondition(level.isValid)
    return level
}

/// Plays `moves` from the start and returns the last result.
func play(_ moves: [Direction], in level: Level) -> (state: GameState, outcome: MoveOutcome) {
    var state = GameState(level: level)
    var outcome = MoveOutcome.playing
    for move in moves {
        let result = Rules.apply(move, to: state, in: level)
        state = result.state
        outcome = result.outcome
        if outcome != .playing { break }
    }
    return (state, outcome)
}

/// Independent check of the par: tries every sequence of swipes shorter than
/// `length` without using the solver, and reports whether any of them wins.
func anyShorterWin(in level: Level, than length: Int) -> Bool {
    func search(_ state: GameState, _ remaining: Int) -> Bool {
        if remaining == 0 { return false }
        for direction in Direction.allCases {
            let result = Rules.apply(direction, to: state, in: level)
            if result.outcome == .won { return true }
            if result.outcome == .playing, result.changed, search(result.state, remaining - 1) { return true }
        }
        return false
    }
    return search(GameState(level: level), length - 1)
}
