import XCTest
@testable import MarbleParModel

final class RulesTests: XCTestCase {

    func testMarbleRollsUntilTheRim() {
        let level = makeLevel([
            "r....",
            ".....",
            "....R",
        ])
        let result = Rules.apply(.right, to: GameState(level: level), in: level)
        XCTAssertEqual(result.state.marbles, [.onBoard(Cell(x: 4, y: 0))])
        XCTAssertEqual(result.rolls.first?.end, .wall)
        XCTAssertEqual(result.rolls.first?.distance, 4)
        XCTAssertEqual(result.outcome, .playing)
    }

    func testMarbleStopsAgainstWallBlock() {
        let level = makeLevel([
            "r..#.",
            "....R",
        ])
        let result = Rules.apply(.right, to: GameState(level: level), in: level)
        XCTAssertEqual(result.state.marbles, [.onBoard(Cell(x: 2, y: 0))])
        XCTAssertEqual(result.rolls.first?.end, .wall)
    }

    func testMarblesLineUpBehindEachOther() {
        let level = makeLevel([
            "r.b..",
            ".....",
            "R...B",
        ])
        let result = Rules.apply(.right, to: GameState(level: level), in: level)
        XCTAssertEqual(result.state.marbles, [.onBoard(Cell(x: 3, y: 0)), .onBoard(Cell(x: 4, y: 0))])
        // The front marble (blue, index 1) is processed first.
        XCTAssertEqual(result.rolls.map(\.marble), [1, 0])
        XCTAssertEqual(result.rolls[1].end, .marble(1))

        let back = Rules.apply(.left, to: result.state, in: level)
        XCTAssertEqual(back.state.marbles, [.onBoard(Cell(x: 0, y: 0)), .onBoard(Cell(x: 1, y: 0))])
        XCTAssertEqual(back.rolls.map(\.marble), [0, 1])
    }

    func testMarbleDropsIntoItsOwnCupAndStaysThere() {
        let level = makeLevel([
            "r.R..",
        ])
        let result = Rules.apply(.right, to: GameState(level: level), in: level)
        XCTAssertEqual(result.state.marbles, [.inCup])
        XCTAssertEqual(result.rolls.first?.to, Cell(x: 2, y: 0))
        XCTAssertEqual(result.rolls.first?.end, .cup)
        XCTAssertEqual(result.outcome, .won)
    }

    func testOtherMarblesRollOverAClosedCup() {
        let level = makeLevel([
            "br.R.",
            "....B",
        ])
        // Red sinks first; blue, right behind it, rolls over the closed cup.
        let result = Rules.apply(.right, to: GameState(level: level), in: level)
        XCTAssertEqual(result.state.marbles, [.inCup, .onBoard(Cell(x: 4, y: 0))])
        XCTAssertEqual(result.outcome, .playing)

        // And over it again on a later swipe.
        let back = Rules.apply(.left, to: result.state, in: level)
        XCTAssertEqual(back.state.marbles, [.inCup, .onBoard(Cell(x: 0, y: 0))])
    }

    func testWrongCupFailsTheAttempt() {
        let level = makeLevel([
            "r.B.R",
            "b....",
        ])
        let result = Rules.apply(.right, to: GameState(level: level), in: level)
        XCTAssertEqual(result.outcome, .failed)
        XCTAssertEqual(result.state.marbles[0], .lost)
        XCTAssertEqual(result.rolls.first { $0.marble == 0 }?.end, .wrongCup)
    }

    func testHoleFailsTheAttempt() {
        let level = makeLevel([
            "r.O.R",
        ])
        let result = Rules.apply(.right, to: GameState(level: level), in: level)
        XCTAssertEqual(result.outcome, .failed)
        XCTAssertEqual(result.rolls.first?.end, .hole)
        XCTAssertEqual(result.rolls.first?.to, Cell(x: 2, y: 0))
    }

    func testLevelIsWonOnlyWhenEveryMarbleIsHome() {
        let level = makeLevel([
            "r.R",
            "...",
            "b.B",
        ])
        let result = Rules.apply(.right, to: GameState(level: level), in: level)
        XCTAssertEqual(result.outcome, .won)

        let partial = makeLevel([
            "r.R",
            "#..",
            ".bB",
        ])
        let first = Rules.apply(.right, to: GameState(level: partial), in: partial)
        XCTAssertEqual(first.outcome, .won)
        let one = makeLevel([
            "r.R",
            "B.b",
        ])
        XCTAssertEqual(Rules.apply(.right, to: GameState(level: one), in: one).outcome, .playing)
    }

    func testSwipeThatMovesNothingIsReportedAsUnchanged() {
        let level = makeLevel([
            "r...",
            "...R",
        ])
        let result = Rules.apply(.left, to: GameState(level: level), in: level)
        XCTAssertFalse(result.changed)
        XCTAssertEqual(result.state, GameState(level: level))
    }

    func testVerticalSwipes() {
        let level = makeLevel([
            "r.",
            "..",
            "b.",
            "..",
            ".R",
            "B.",
        ])
        let down = Rules.apply(.down, to: GameState(level: level), in: level)
        // Blue is in front, drops into its cup; red rolls over the closed cup to the rim.
        XCTAssertEqual(down.state.marbles, [.onBoard(Cell(x: 0, y: 5)), .inCup])
        XCTAssertEqual(down.rolls.map(\.marble), [1, 0])
    }

    func testStars() {
        XCTAssertEqual(Rules.stars(swipes: 5, par: 5), 3)
        XCTAssertEqual(Rules.stars(swipes: 6, par: 5), 2)
        XCTAssertEqual(Rules.stars(swipes: 7, par: 5), 2)
        XCTAssertEqual(Rules.stars(swipes: 8, par: 5), 1)
        XCTAssertEqual(Rules.stars(swipes: 40, par: 5), 1)
    }

    func testLevelValidation() {
        var level = makeLevel(["r.R"])
        XCTAssertTrue(level.isValid)
        level.cups = []
        XCTAssertFalse(level.isValid)
        level = makeLevel(["r.R"])
        level.walls = [Cell(x: 0, y: 0)]
        XCTAssertFalse(level.isValid)
        level.walls = [Cell(x: 9, y: 0)]
        XCTAssertFalse(level.isValid)
    }
}
