import XCTest
@testable import MarbleParModel

final class SolverTests: XCTestCase {

    func testFindsTheShortestSolution() {
        let level = makeLevel([
            "r....",
            ".....",
            "....R",
        ])
        let moves = Solver.solve(level).moves
        XCTAssertEqual(moves?.count, 2)
        XCTAssertEqual(play(moves ?? [], in: level).outcome, .won)
        XCTAssertFalse(anyShorterWin(in: level, than: 2))
    }

    func testAvoidsTheWrongCupAndTheHole() {
        let level = makeLevel([
            "r...R",
            "..B..",
            "b.O..",
        ])
        // Swiping right at once drops blue into the hole.
        XCTAssertEqual(play([.right], in: level).outcome, .failed)
        guard let moves = Solver.solve(level).moves else { return XCTFail("no solution") }
        XCTAssertEqual(play(moves, in: level).outcome, .won)
        XCTAssertFalse(anyShorterWin(in: level, than: moves.count))
        XCTAssertGreaterThan(moves.count, 1)
    }

    func testReportsUnsolvableLevels() {
        // The marble can only slide along the rim and never crosses the cup.
        let level = makeLevel([
            "r...",
            "....",
            ".R..",
            "....",
        ])
        XCTAssertEqual(Solver.solve(level), .unsolvable)
    }

    func testGivesUpAtTheStateLimit() {
        let level = makeLevel([
            "r.....",
            ".#....",
            "....#.",
            "..R...",
            "......",
        ])
        XCTAssertEqual(Solver.solve(level, stateLimit: 2), .limitExceeded)
    }

    func testHintIsTheFirstSwipeOfAShortestSolution() {
        let level = makeLevel([
            "r....",
            ".....",
            "....R",
        ])
        var state = GameState(level: level)
        var swipes = 0
        while !state.isWon {
            guard let hint = Solver.hint(for: level, from: state) else { return XCTFail("no hint") }
            let remaining = Solver.solve(level, from: state).moves!.count
            state = Rules.apply(hint, to: state, in: level).state
            swipes += 1
            if !state.isWon {
                XCTAssertEqual(Solver.solve(level, from: state).moves!.count, remaining - 1)
            }
        }
        XCTAssertEqual(swipes, 2)
    }

    func testHintFromAPositionOffTheShortestPath() {
        let level = makeLevel([
            "r....",
            ".....",
            "....R",
        ])
        let detour = Rules.apply(.down, to: GameState(level: level), in: level).state
        let hint = Solver.hint(for: level, from: detour)
        XCTAssertNotNil(hint)
        let rest = Solver.solve(level, from: detour).moves!
        XCTAssertEqual(rest.first, hint)
    }

    func testTrapCount() {
        let level = makeLevel([
            "r.O.",
            "....",
            "R...",
        ])
        // From the start, swiping right drops the marble into the hole.
        XCTAssertEqual(Solver.trapCount(in: level, along: [.down]), 1)
    }
}
