import Foundation

public enum SolverResult: Hashable, Sendable {
    /// The shortest sequence of swipes that wins. Its length is the par.
    case solved([Direction])
    /// Every reachable position was searched and none of them wins.
    case unsolvable
    /// The search hit the state limit before finding an answer.
    case limitExceeded

    public var moves: [Direction]? {
        if case .solved(let moves) = self { return moves }
        return nil
    }
}

/// Breadth-first search over all positions. A position is the place of every
/// marble plus which cups are closed; each has at most four successors.
public enum Solver {

    /// A level is only used when the solver finishes within this many positions.
    public static let defaultStateLimit = 200_000

    public static func solve(
        _ level: Level,
        from start: GameState? = nil,
        stateLimit: Int = defaultStateLimit
    ) -> SolverResult {
        let start = start ?? GameState(level: level)
        if start.isFailed { return .unsolvable }
        if start.isWon { return .solved([]) }

        var states: [GameState] = [start]
        var parents: [(state: Int, move: Direction)] = [(-1, .up)]
        var seen: [GameState: Int] = [start: 0]
        var head = 0

        while head < states.count {
            let current = states[head]
            for direction in Direction.allCases {
                let result = Rules.apply(direction, to: current, in: level)
                if result.outcome == .failed || seen[result.state] != nil { continue }
                if result.outcome == .won {
                    var moves = [direction]
                    var index = head
                    while index != 0 {
                        moves.append(parents[index].move)
                        index = parents[index].state
                    }
                    return .solved(moves.reversed())
                }
                if states.count >= stateLimit { return .limitExceeded }
                seen[result.state] = states.count
                states.append(result.state)
                parents.append((head, direction))
            }
            head += 1
        }
        return .unsolvable
    }

    /// The best next swipe from `state`: the first swipe of a shortest solution.
    public static func hint(for level: Level, from state: GameState) -> Direction? {
        solve(level, from: state).moves?.first
    }

    /// Counts the swipes that fail at once from the positions along `solution`.
    /// This is the fourth difficulty dial, next to board size, marbles and par.
    public static func trapCount(in level: Level, along solution: [Direction]) -> Int {
        var state = GameState(level: level)
        var traps = 0
        for move in solution {
            for direction in Direction.allCases
            where Rules.apply(direction, to: state, in: level).outcome == .failed {
                traps += 1
            }
            state = Rules.apply(move, to: state, in: level).state
        }
        return traps
    }
}
