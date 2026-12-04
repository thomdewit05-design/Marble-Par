import SwiftUI

/// Connects one level being played to the screen and to the scene.
final class GameViewModel: ObservableObject {

    @Published private(set) var levelNumber: Int
    @Published private(set) var swipes = 0
    /// The status as shown on screen. It follows the session once the
    /// animation of the last swipe has finished.
    @Published private(set) var status: GameSession.Status = .playing

    let scene = TrayScene(size: CGSize(width: 390, height: 600))
    private var session: GameSession

    init(startLevel: Int = 1) {
        levelNumber = startLevel
        session = GameSession(level: Self.makeLevel(startLevel))
        scene.swipeHandler = { [weak self] direction in
            self?.swipe(direction)
        }
        scene.settledHandler = { [weak self] in
            self?.sync()
        }
        scene.show(level: session.level, state: session.state)
    }

    var par: Int {
        session.level.par
    }

    /// Phase 2 only offers the one free undo per level.
    var canUndo: Bool {
        status == .failed && session.canUndo && session.undoIsFree
    }

    var hasNextLevel: Bool {
        levelNumber < LevelBands.lastSupportedLevel
    }

    func undo() {
        guard canUndo, session.undo() else { return }
        showCurrentPosition()
    }

    func restart() {
        session.restart()
        showCurrentPosition()
    }

    func nextLevel() {
        guard status == .won, hasNextLevel else { return }
        levelNumber += 1
        session = GameSession(level: Self.makeLevel(levelNumber))
        showCurrentPosition()
    }

    private func swipe(_ direction: Direction) -> MoveResult? {
        let result = session.swipe(direction)
        swipes = session.swipes
        return result
    }

    private func showCurrentPosition() {
        scene.show(level: session.level, state: session.state)
        sync()
    }

    private func sync() {
        swipes = session.swipes
        status = session.status
    }

    /// The tests prove that every supported level number can be generated.
    private static func makeLevel(_ number: Int) -> Level {
        guard let level = LevelBands.level(number) else { fatalError() }
        return level
    }
}
