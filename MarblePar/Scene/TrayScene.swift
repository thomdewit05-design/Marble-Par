import SpriteKit

/// Draws the tray and plays the animation that goes with each swipe.
/// It holds no rules and no physics: the model computes the outcome of a
/// swipe on the grid, and the scene only shows it.
final class TrayScene: SKScene {

    /// Asks the game to tilt the tray. Returns nil when the swipe is ignored.
    var swipeHandler: ((Direction) -> MoveResult?)?
    /// Called once the animation of a swipe has finished.
    var settledHandler: (() -> Void)?

    private enum Layer {
        static let tray: CGFloat = 0
        static let shade: CGFloat = 0.5
        static let fixture: CGFloat = 1
        static let sunkMarble: CGFloat = 2
        /// A marble's shadow sits one below its marble: above the fixtures
        /// and the sunk marbles, below every rolling marble.
        static let marble: CGFloat = 4
    }

    private enum Timing {
        static let tiltIn: TimeInterval = 0.10
        static let tiltBack: TimeInterval = 0.16
        static let bounce: TimeInterval = 0.11
        static let sink: TimeInterval = 0.22
        /// Cells per second squared. One cell takes 0.115 s, nine take 0.345 s.
        static let acceleration: CGFloat = 151
    }

    private static let swipeThreshold: CGFloat = 24
    private static let sunkScale: CGFloat = 0.62
    private static let sunkDarkening: CGFloat = 0.28

    private struct MarbleParts {
        let root: SKNode
        let shadow: SKSpriteNode
        let body: SKSpriteNode
    }

    /// The textures for one level at one size. Drawing them takes a moment,
    /// so they are kept until the level or the size changes.
    private struct Art {
        let level: Level
        let tile: CGFloat
        let tray: SKTexture
        let shade: SKTexture
        let wall: SKTexture
        let hole: SKTexture
        let gloss: SKTexture
        let shadow: SKTexture
        let cups: [MarbleColor: SKTexture]
        let bodies: [MarbleColor: SKTexture]
    }

    private var level: Level?
    private var state: GameState?
    /// Moves and squashes a little to show the tilt.
    private let tiltNode = SKNode()
    /// Holds everything on the tray; shakes on a mistake.
    private let board = SKNode()
    private var shade: SKSpriteNode?
    private var marbles: [MarbleParts] = []
    private var art: Art?
    private var tile: CGFloat = 0
    private var trayCenter = CGPoint.zero
    private var isAnimating = false
    private var touchStart: CGPoint?

    override init(size: CGSize) {
        super.init(size: size)
        scaleMode = .resizeFill
        backgroundColor = Palette.background.skColor
        addChild(tiltNode)
        tiltNode.addChild(board)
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

    private var shadowRest: CGPoint {
        CGPoint(x: tile * 0.07, y: -tile * 0.09)
    }

    private func rebuild() {
        removeAllActions()
        tiltNode.removeAllActions()
        tiltNode.setScale(1)
        board.removeAllActions()
        board.position = .zero
        board.removeAllChildren()
        marbles = []
        shade = nil
        touchStart = nil
        SoundPlayer.shared.stopRolling()
        if isAnimating {
            // A running animation was cut short; the position is final anyway.
            isAnimating = false
            settledHandler?()
        }
        guard let level, let state, size.width > 0, size.height > 0 else { return }

        let margin: CGFloat = 12
        let columns = CGFloat(level.width)
        let rows = CGFloat(level.height)
        // 1.4 extra tiles leave room for the rim and the tray's shadow.
        tile = min((size.width - 2 * margin) / (columns + 1.4), (size.height - 2 * margin) / (rows + 1.4), 76)
        guard tile > 4 else { return }
        trayCenter = CGPoint(x: size.width / 2, y: size.height / 2)
        tiltNode.position = trayCenter

        let art = currentArt(for: level)

        let tray = SKSpriteNode(texture: art.tray)
        tray.zPosition = Layer.tray
        board.addChild(tray)

        let shade = SKSpriteNode(texture: art.shade)
        shade.alpha = 0
        shade.zPosition = Layer.shade
        board.addChild(shade)
        self.shade = shade

        for cell in level.walls {
            let wall = SKSpriteNode(texture: art.wall)
            wall.position = point(for: cell)
            wall.zPosition = Layer.fixture
            board.addChild(wall)
        }

        for cell in level.holes {
            let hole = SKSpriteNode(texture: art.hole)
            hole.position = point(for: cell)
            hole.zPosition = Layer.fixture
            board.addChild(hole)
        }

        for cup in level.cups {
            let node = SKSpriteNode(texture: art.cups[cup.color])
            node.position = point(for: cup.cell)
            node.zPosition = Layer.fixture
            board.addChild(node)
        }

        for (index, marble) in level.marbles.enumerated() {
            let root = SKNode()
            root.zPosition = Layer.marble

            let shadow = SKSpriteNode(texture: art.shadow)
            shadow.position = shadowRest
            shadow.zPosition = -1
            root.addChild(shadow)

            let body = SKSpriteNode(texture: art.bodies[marble.color])
            body.color = .black
            root.addChild(body)

            let gloss = SKSpriteNode(texture: art.gloss)
            gloss.zPosition = 0.1
            root.addChild(gloss)

            switch state.marbles[index] {
            case .onBoard(let cell):
                root.position = point(for: cell)
            case .inCup:
                if let cup = level.cups.first(where: { $0.color == marble.color }) {
                    root.position = point(for: cup.cell)
                }
                root.setScale(Self.sunkScale)
                root.zPosition = Layer.sunkMarble
                shadow.alpha = 0
                body.colorBlendFactor = Self.sunkDarkening
            case .lost:
                root.isHidden = true
            }
            board.addChild(root)
            marbles.append(MarbleParts(root: root, shadow: shadow, body: body))
        }
    }

    private func currentArt(for level: Level) -> Art {
        if let art, art.level == level, art.tile == tile {
            return art
        }
        var cups: [MarbleColor: SKTexture] = [:]
        var bodies: [MarbleColor: SKTexture] = [:]
        for marble in level.marbles {
            let pattern = MarblePattern.standard(for: marble.color)
            cups[marble.color] = TrayArt.cup(color: marble.color, pattern: pattern, tile: tile)
            bodies[marble.color] = TrayArt.marbleBody(color: marble.color, pattern: pattern, tile: tile)
        }
        let fresh = Art(
            level: level,
            tile: tile,
            tray: TrayArt.tray(
                floor: CGSize(width: CGFloat(level.width) * tile, height: CGFloat(level.height) * tile),
                rim: tile * 0.25,
                tile: tile
            ),
            shade: TrayArt.tiltShade(),
            wall: TrayArt.wall(tile: tile),
            hole: TrayArt.hole(tile: tile),
            gloss: TrayArt.marbleGloss(tile: tile),
            shadow: TrayArt.marbleShadow(tile: tile),
            cups: cups,
            bodies: bodies
        )
        art = fresh
        return fresh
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
        Haptics.shared.prepare()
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

    // MARK: - Animation of a swipe

    private func animate(_ result: MoveResult) {
        isAnimating = true
        // The direction of the swipe in scene coordinates (y points up).
        let dx = CGFloat(result.direction.dx)
        let dy = CGFloat(-result.direction.dy)
        let tile = self.tile
        var longestRoll: TimeInterval = 0
        var longestTotal: TimeInterval = 0

        for roll in result.rolls where roll.marble < marbles.count {
            let parts = marbles[roll.marble]
            let distance = CGFloat(roll.distance)
            let start = point(for: roll.from)
            let end = point(for: roll.to)
            var steps: [SKAction] = []
            var rollTime: TimeInterval = 0
            var tail: TimeInterval = 0

            if distance > 0 {
                // Constant acceleration, the same for every marble, so marbles
                // in a row keep their distance and never overlap.
                rollTime = TimeInterval((2 * distance / Timing.acceleration).squareRoot())
                steps.append(SKAction.customAction(withDuration: rollTime) { node, elapsed in
                    let travelled = min(distance, 0.5 * Timing.acceleration * elapsed * elapsed) * tile
                    node.position = CGPoint(x: start.x + dx * travelled, y: start.y + dy * travelled)
                })
                steps.append(SKAction.move(to: end, duration: 0))

                let spin = SKAction.rotate(byAngle: -(dx + dy) * distance * 0.8, duration: rollTime)
                spin.timingMode = .easeIn
                parts.body.run(spin)
            }

            // Louder and stronger after a longer run.
            let force = min(1, 0.35 + distance * 0.2)

            switch roll.end {
            case .wall, .marble:
                if distance > 0 {
                    let effect: SoundPlayer.Effect
                    if case .marble = roll.end {
                        effect = .clink
                    } else {
                        effect = .tick
                    }
                    steps.append(SKAction.run {
                        SoundPlayer.shared.play(effect, volume: Float(force))
                        Haptics.shared.stop(intensity: force)
                    })
                    // A small bounce back from whatever stopped the marble.
                    let recoil = tile * min(0.08, 0.03 * distance)
                    let back = SKAction.moveBy(x: -dx * recoil, y: -dy * recoil, duration: Timing.bounce * 0.45)
                    back.timingMode = .easeOut
                    let settle = SKAction.move(to: end, duration: Timing.bounce * 0.55)
                    settle.timingMode = .easeIn
                    steps.append(back)
                    steps.append(settle)
                    tail = Timing.bounce
                }

            case .cup:
                // Sinks into its cup with a short turn.
                steps.append(SKAction.run {
                    SoundPlayer.shared.play(.plop)
                    Haptics.shared.stop(intensity: 1)
                    parts.root.zPosition = Layer.sunkMarble
                    parts.shadow.run(SKAction.fadeOut(withDuration: Timing.sink * 0.6))
                    parts.body.run(SKAction.group([
                        SKAction.rotate(byAngle: .pi, duration: Timing.sink),
                        SKAction.colorize(with: .black, colorBlendFactor: Self.sunkDarkening, duration: Timing.sink)
                    ]))
                })
                let sink = SKAction.scale(to: Self.sunkScale, duration: Timing.sink)
                sink.timingMode = .easeOut
                steps.append(sink)
                tail = Timing.sink

            case .wrongCup, .hole:
                // Drops out of sight while the tray shakes.
                steps.append(SKAction.run { [weak self] in
                    SoundPlayer.shared.play(.fall)
                    Haptics.shared.failure()
                    self?.shake()
                })
                let drop = SKAction.group([
                    SKAction.scale(to: 0.15, duration: Timing.sink),
                    SKAction.fadeOut(withDuration: Timing.sink)
                ])
                drop.timingMode = .easeIn
                steps.append(drop)
                tail = Timing.sink + 0.1
            }

            parts.root.run(SKAction.sequence(steps))
            longestRoll = max(longestRoll, rollTime)
            longestTotal = max(longestTotal, rollTime + tail)
        }

        let hold = max(0, longestRoll - Timing.tiltIn)
        tilt(dx: dx, dy: dy, hold: hold)

        if longestRoll > 0 {
            SoundPlayer.shared.startRolling()
        }

        let total = max(longestTotal, Timing.tiltIn + hold + Timing.tiltBack) + 0.03
        run(SKAction.sequence([
            SKAction.wait(forDuration: longestRoll),
            SKAction.run { SoundPlayer.shared.stopRolling() },
            SKAction.wait(forDuration: total - longestRoll),
            SKAction.run { [weak self] in
                guard let self, self.isAnimating else { return }
                self.isAnimating = false
                self.settledHandler?()
            }
        ]))
    }

    /// Shows the tray tipping towards the swipe and springing back. Seen from
    /// straight above, a real tilt of 6 degrees is all but invisible, so it is
    /// drawn the way the eye reads it: the tray slides and squashes a little,
    /// the low side darkens, and every shadow leans the same way.
    private func tilt(dx: CGFloat, dy: CGFloat, hold: TimeInterval) {
        let slide = tile * 0.07
        let squash: CGFloat = 0.975

        let lean = SKAction.group([
            SKAction.move(to: CGPoint(x: trayCenter.x + dx * slide, y: trayCenter.y + dy * slide), duration: Timing.tiltIn),
            SKAction.scaleX(to: dx != 0 ? squash : 1, y: dy != 0 ? squash : 1, duration: Timing.tiltIn)
        ])
        lean.timingMode = .easeOut
        let overshoot = SKAction.group([
            SKAction.move(
                to: CGPoint(x: trayCenter.x - dx * slide * 0.3, y: trayCenter.y - dy * slide * 0.3),
                duration: Timing.tiltBack * 0.55
            ),
            SKAction.scaleX(to: 1, y: 1, duration: Timing.tiltBack * 0.55)
        ])
        overshoot.timingMode = .easeInEaseOut
        let rest = SKAction.move(to: trayCenter, duration: Timing.tiltBack * 0.45)
        rest.timingMode = .easeOut
        tiltNode.run(SKAction.sequence([lean, SKAction.wait(forDuration: hold), overshoot, rest]))

        if let shade, let level {
            // The shade texture is dark on its right-hand side.
            let floor = CGSize(width: CGFloat(level.width) * tile, height: CGFloat(level.height) * tile)
            if dx != 0 {
                shade.size = floor
                shade.zRotation = dx > 0 ? 0 : .pi
            } else {
                shade.size = CGSize(width: floor.height, height: floor.width)
                shade.zRotation = dy > 0 ? .pi / 2 : -.pi / 2
            }
            shade.run(SKAction.sequence([
                SKAction.fadeAlpha(to: 1, duration: Timing.tiltIn),
                SKAction.wait(forDuration: hold),
                SKAction.fadeAlpha(to: 0, duration: Timing.tiltBack)
            ]))
        }

        let rest0 = shadowRest
        let leaning = CGPoint(x: rest0.x + dx * tile * 0.1, y: rest0.y + dy * tile * 0.1)
        for parts in marbles {
            parts.shadow.run(SKAction.sequence([
                SKAction.move(to: leaning, duration: Timing.tiltIn),
                SKAction.wait(forDuration: hold),
                SKAction.move(to: rest0, duration: Timing.tiltBack)
            ]))
        }
    }

    private func shake() {
        let step = Timing.sink / 5
        board.removeAllActions()
        board.run(SKAction.sequence([
            SKAction.moveBy(x: 5, y: 0, duration: step),
            SKAction.moveBy(x: -10, y: 0, duration: step),
            SKAction.moveBy(x: 8, y: 0, duration: step),
            SKAction.moveBy(x: -5, y: 0, duration: step),
            SKAction.move(to: .zero, duration: step)
        ]))
    }

    // MARK: - Winning

    /// The moment of winning. With `hop`, for three stars, every marble jumps
    /// up once in its cup.
    func celebrate(hop: Bool) {
        SoundPlayer.shared.play(.win)
        Haptics.shared.success()
        guard hop else { return }
        for (index, parts) in marbles.enumerated() {
            let up = SKAction.scale(to: Self.sunkScale * 1.5, duration: 0.14)
            up.timingMode = .easeOut
            let down = SKAction.scale(to: Self.sunkScale, duration: 0.18)
            down.timingMode = .easeIn
            parts.root.run(SKAction.sequence([
                SKAction.wait(forDuration: 0.06 * TimeInterval(index)),
                SKAction.run { parts.root.zPosition = Layer.marble },
                up,
                down,
                SKAction.run { parts.root.zPosition = Layer.sunkMarble }
            ]))
        }
    }
}
