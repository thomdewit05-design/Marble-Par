import SpriteKit

/// Draws the tray and plays the animation that goes with each swipe.
/// It holds no rules: the model computes the outcome of a swipe on the grid,
/// and the scene only shows it.
final class TrayScene: SKScene {

    /// Asks the game to tilt the tray. Returns nil when the swipe is ignored.
    var swipeHandler: ((Direction) -> MoveResult?)?
    /// Called once the animation of a swipe has finished.
    var settledHandler: (() -> Void)?

    private enum Layer {
        static let tray: CGFloat = 0
        static let fixture: CGFloat = 1
        static let sunkMarble: CGFloat = 2
        static let marble: CGFloat = 3
    }

    private static let secondsPerCell: TimeInterval = 0.07
    private static let dropDuration: TimeInterval = 0.16
    private static let swipeThreshold: CGFloat = 24
    private static let sunkScale: CGFloat = 0.62

    private var level: Level?
    private var state: GameState?
    private let board = SKNode()
    private var marbleNodes: [SKShapeNode] = []
    private var tile: CGFloat = 0
    private var isAnimating = false
    private var touchStart: CGPoint?

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = Palette.background.skColor
        addChild(board)
    }

    required init?(coder aDecoder: NSCoder) {
        super.init(coder: aDecoder)
    }

    // MARK: - Showing a position

    /// Shows `state` of `level` at once, without animation. Used when a level
    /// starts, restarts, or a swipe is taken back.
    func show(level: Level, state: GameState) {
        self.level = level
        self.state = state
        rebuild()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        rebuild()
    }

    private func rebuild() {
        removeAllActions()
        board.removeAllChildren()
        marbleNodes = []
        touchStart = nil
        if isAnimating {
            // A running animation was cut short; the position is final anyway.
            isAnimating = false
            settledHandler?()
        }
        guard let level, let state, size.width > 0, size.height > 0 else { return }

        let margin: CGFloat = 24
        let columns = CGFloat(level.width)
        let rows = CGFloat(level.height)
        tile = min((size.width - 2 * margin) / (columns + 0.5), (size.height - 2 * margin) / (rows + 0.5), 76)
        guard tile > 0 else { return }
        board.position = CGPoint(x: size.width / 2, y: size.height / 2)

        let rimWidth = tile * 0.25
        let tray = SKShapeNode(
            rectOf: CGSize(width: columns * tile + rimWidth, height: rows * tile + rimWidth),
            cornerRadius: tile * 0.18
        )
        tray.fillColor = Palette.tray.skColor
        tray.strokeColor = Palette.rim.skColor
        tray.lineWidth = rimWidth
        tray.zPosition = Layer.tray
        board.addChild(tray)

        for cell in level.walls {
            let wall = SKShapeNode(rectOf: CGSize(width: tile * 0.92, height: tile * 0.92), cornerRadius: tile * 0.12)
            wall.fillColor = Palette.rim.skColor
            wall.strokeColor = .clear
            wall.position = point(for: cell)
            wall.zPosition = Layer.fixture
            board.addChild(wall)
        }

        for cell in level.holes {
            let hole = SKShapeNode(circleOfRadius: tile * 0.4)
            hole.fillColor = Palette.hole.skColor
            hole.strokeColor = .clear
            hole.position = point(for: cell)
            hole.zPosition = Layer.fixture
            board.addChild(hole)
        }

        for cup in level.cups {
            let ring = SKShapeNode(circleOfRadius: tile * 0.36)
            ring.fillColor = Palette.rim.skColor
            ring.strokeColor = Palette.marble(cup.color).skColor
            ring.lineWidth = tile * 0.1
            ring.position = point(for: cup.cell)
            ring.zPosition = Layer.fixture
            board.addChild(ring)
        }

        for (index, marble) in level.marbles.enumerated() {
            let node = SKShapeNode(circleOfRadius: tile * 0.36)
            node.fillColor = Palette.marble(marble.color).skColor
            node.strokeColor = .clear
            node.zPosition = Layer.marble
            switch state.marbles[index] {
            case .onBoard(let cell):
                node.position = point(for: cell)
            case .inCup:
                if let cup = level.cups.first(where: { $0.color == marble.color }) {
                    node.position = point(for: cup.cell)
                }
                node.setScale(Self.sunkScale)
                node.zPosition = Layer.sunkMarble
            case .lost:
                node.isHidden = true
            }
            board.addChild(node)
            marbleNodes.append(node)
        }
    }

    /// The centre of a cell, in the coordinates of the board node.
    /// Row 0 of the model is the top row; the scene's y axis points up.
    private func point(for cell: Cell) -> CGPoint {
        guard let level else { return .zero }
        return CGPoint(
            x: (CGFloat(cell.x) - CGFloat(level.width) / 2 + 0.5) * tile,
            y: (CGFloat(level.height) / 2 - CGFloat(cell.y) - 0.5) * tile
        )
    }

    // MARK: - Swipes

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStart = touches.first?.location(in: self)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let start = touchStart, let current = touches.first?.location(in: self) else { return }
        let dx = current.x - start.x
        let dy = current.y - start.y
        guard max(abs(dx), abs(dy)) >= Self.swipeThreshold else { return }
        touchStart = nil
        let direction: Direction
        if abs(dx) > abs(dy) {
            direction = dx > 0 ? .right : .left
        } else {
            direction = dy > 0 ? .up : .down
        }
        swipe(direction)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStart = nil
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchStart = nil
    }

    private func swipe(_ direction: Direction) {
        guard !isAnimating, let result = swipeHandler?(direction) else { return }
        state = result.state
        animate(result)
    }

    // MARK: - Animation

    private func animate(_ result: MoveResult) {
        isAnimating = true
        var longest: TimeInterval = 0

        for roll in result.rolls where roll.marble < marbleNodes.count {
            let node = marbleNodes[roll.marble]
            var duration = TimeInterval(roll.distance) * Self.secondsPerCell
            var steps: [SKAction] = [SKAction.move(to: point(for: roll.to), duration: duration)]

            switch roll.end {
            case .wall, .marble:
                break
            case .cup:
                steps.append(SKAction.run { node.zPosition = Layer.sunkMarble })
                steps.append(SKAction.scale(to: Self.sunkScale, duration: Self.dropDuration))
                duration += Self.dropDuration
            case .wrongCup, .hole:
                steps.append(SKAction.group([
                    SKAction.scale(to: 0.1, duration: Self.dropDuration),
                    SKAction.fadeOut(withDuration: Self.dropDuration)
                ]))
                duration += Self.dropDuration
            }

            node.run(SKAction.sequence(steps))
            longest = max(longest, duration)
        }

        run(SKAction.sequence([
            SKAction.wait(forDuration: longest + 0.05),
            SKAction.run { [weak self] in
                guard let self, self.isAnimating else { return }
                self.isAnimating = false
                self.settledHandler?()
            }
        ]))
    }
}
