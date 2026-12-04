import XCTest
@testable import MarbleParModel

final class GameSessionTests: XCTestCase {

    private let level = makeLevel([
        "r.O..",
        ".....",
        "....R",
    ], par: 2)

    func testWinningAtParGivesThreeStars() {
        var session = GameSession(level: level)
        XCTAssertNil(session.stars)
        session.swipe(.down)
        XCTAssertEqual(session.status, .playing)
        session.swipe(.right)
        XCTAssertEqual(session.status, .won)
        XCTAssertEqual(session.swipes, 2)
        XCTAssertEqual(session.stars, 3)
        XCTAssertNil(session.swipe(.left), "no swipes after the level is over")
    }

    func testSwipeThatMovesNothingDoesNotCount() {
        var session = GameSession(level: level)
        XCTAssertNil(session.swipe(.up))
        XCTAssertEqual(session.swipes, 0)
    }

    func testFirstUndoIsFreeAndLaterOnesMustBePaid() {
        var session = GameSession(level: level)
        XCTAssertFalse(session.canUndo, "undo is only offered after a failure")
        XCTAssertFalse(session.undo())

        session.swipe(.right) // into the hole
        XCTAssertEqual(session.status, .failed)
        XCTAssertEqual(session.swipes, 1)
        XCTAssertTrue(session.canUndo)
        XCTAssertTrue(session.undoIsFree)
        XCTAssertTrue(session.undo())
        XCTAssertEqual(session.status, .playing)
        XCTAssertEqual(session.swipes, 0)
        XCTAssertEqual(session.state, GameState(level: level))

        session.swipe(.right)
        XCTAssertFalse(session.undoIsFree)
        XCTAssertFalse(session.undo(), "the second undo is not free")
        XCTAssertEqual(session.status, .failed)
        XCTAssertTrue(session.undo(paid: true))
        XCTAssertEqual(session.status, .playing)
    }

    func testRestartIsAlwaysPossibleButDoesNotRefillTheFreeUndo() {
        var session = GameSession(level: level)
        session.swipe(.right)
        session.undo()
        session.swipe(.down)
        session.restart()
        XCTAssertEqual(session.swipes, 0)
        XCTAssertEqual(session.status, .playing)
        XCTAssertEqual(session.state, GameState(level: level))
        XCTAssertFalse(session.undoIsFree)

        session.swipe(.right)
        session.restart()
        XCTAssertEqual(session.status, .playing)
    }

    func testHintLeadsToAParFinish() {
        var session = GameSession(level: level)
        while session.status == .playing {
            guard let hint = session.hint() else { return XCTFail("no hint") }
            session.swipe(hint)
        }
        XCTAssertEqual(session.stars, 3)
        XCTAssertNil(session.hint())
    }

    func testExtraSwipesCostStars() {
        var session = GameSession(level: level)
        for direction in [Direction.down, .up, .down, .right] { session.swipe(direction) }
        XCTAssertEqual(session.status, .won)
        XCTAssertEqual(session.stars, 2)
    }
}
