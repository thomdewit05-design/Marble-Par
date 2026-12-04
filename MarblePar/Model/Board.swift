import Foundation

/// A square on the tray. `x` counts from the left, `y` from the top.
public struct Cell: Hashable, Codable, Sendable {
    public var x: Int
    public var y: Int

    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }

    public func moved(_ direction: Direction) -> Cell {
        Cell(x: x + direction.dx, y: y + direction.dy)
    }
}

/// The four swipes. The order of `allCases` is fixed: the solver relies on it
/// to return the same solution on every device.
public enum Direction: String, CaseIterable, Codable, Sendable {
    case up, right, down, left

    public var dx: Int {
        switch self {
        case .left: return -1
        case .right: return 1
        case .up, .down: return 0
        }
    }

    public var dy: Int {
        switch self {
        case .up: return -1
        case .down: return 1
        case .left, .right: return 0
        }
    }
}

/// The five marble colours, in the order in which levels introduce them.
public enum MarbleColor: String, CaseIterable, Codable, Sendable {
    case red, blue, yellow, green, purple
}

public struct Marble: Hashable, Codable, Sendable {
    public var color: MarbleColor
    public var cell: Cell

    public init(color: MarbleColor, cell: Cell) {
        self.color = color
        self.cell = cell
    }
}

public struct Cup: Hashable, Codable, Sendable {
    public var color: MarbleColor
    public var cell: Cell

    public init(color: MarbleColor, cell: Cell) {
        self.color = color
        self.cell = cell
    }
}

/// One puzzle: the tray, what is on it, and the par the solver computed.
public struct Level: Hashable, Codable, Sendable {
    public var number: Int
    public var seed: UInt64
    public var width: Int
    public var height: Int
    public var walls: [Cell]
    public var holes: [Cell]
    public var cups: [Cup]
    public var marbles: [Marble]
    /// Exact minimum number of swipes, computed by `Solver`.
    public var par: Int
    /// Number of swipes along the par solution that would fail at once.
    public var trapCount: Int

    public init(
        number: Int = 0,
        seed: UInt64 = 0,
        width: Int,
        height: Int,
        walls: [Cell] = [],
        holes: [Cell] = [],
        cups: [Cup],
        marbles: [Marble],
        par: Int = 0,
        trapCount: Int = 0
    ) {
        self.number = number
        self.seed = seed
        self.width = width
        self.height = height
        self.walls = walls
        self.holes = holes
        self.cups = cups
        self.marbles = marbles
        self.par = par
        self.trapCount = trapCount
    }

    public func contains(_ cell: Cell) -> Bool {
        cell.x >= 0 && cell.x < width && cell.y >= 0 && cell.y < height
    }

    /// True when the level is well formed: everything on the board, nothing
    /// stacked on one square, and exactly one cup for every marble colour.
    public var isValid: Bool {
        guard width > 0, height > 0, !marbles.isEmpty else { return false }
        let cells = walls + holes + cups.map(\.cell) + marbles.map(\.cell)
        guard cells.allSatisfy(contains), Set(cells).count == cells.count else { return false }
        let marbleColors = marbles.map(\.color)
        let cupColors = cups.map(\.color)
        return Set(marbleColors).count == marbleColors.count
            && Set(cupColors).count == cupColors.count
            && Set(marbleColors) == Set(cupColors)
    }
}
