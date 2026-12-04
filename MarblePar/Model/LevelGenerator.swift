import Foundation

/// What the generator aims for. Difficulty is steered with four dials: the
/// board size, the number of marbles, the par and the number of traps.
public struct LevelSpec: Hashable, Sendable {
    public var width: Int
    public var height: Int
    public var marbles: ClosedRange<Int>
    public var par: ClosedRange<Int>
    public var walls: ClosedRange<Int>
    public var holes: ClosedRange<Int>
    public var traps: ClosedRange<Int>

    public init(
        width: Int,
        height: Int,
        marbles: ClosedRange<Int>,
        par: ClosedRange<Int>,
        walls: ClosedRange<Int>,
        holes: ClosedRange<Int> = 0...0,
        traps: ClosedRange<Int> = 0...Int.max
    ) {
        self.width = width
        self.height = height
        self.marbles = marbles
        self.par = par
        self.walls = walls
        self.holes = holes
        self.traps = traps
    }
}

public enum LevelGenerator {

    /// Raise this whenever the generator or the rules change in a way that
    /// alters its output. It is part of every seed.
    public static let version: UInt64 = 1

    /// Builds a level for `spec` from a fixed seed. The same seed always gives
    /// the same level. Candidates without a solution, with a par outside the
    /// target range, or that the solver cannot finish are thrown away.
    public static func generate(
        spec: LevelSpec,
        seed: UInt64,
        number: Int = 0,
        maxAttempts: Int = 20_000
    ) -> Level? {
        var random = SplitMix64(seed: seed)
        for _ in 0..<maxAttempts {
            var level = candidate(spec: spec, random: &random)
            guard let solution = Solver.solve(level).moves,
                  spec.par.contains(solution.count) else { continue }
            let traps = Solver.trapCount(in: level, along: solution)
            guard spec.traps.contains(traps) else { continue }
            level.number = number
            level.seed = seed
            level.par = solution.count
            level.trapCount = traps
            return level
        }
        return nil
    }

    /// Puts wall blocks, cups, marbles and holes on an empty board.
    private static func candidate(spec: LevelSpec, random: inout SplitMix64) -> Level {
        var cells: [Cell] = []
        for y in 0..<spec.height {
            for x in 0..<spec.width {
                cells.append(Cell(x: x, y: y))
            }
        }
        random.shuffle(&cells)

        let marbleCount = random.next(in: spec.marbles)
        let wallCount = random.next(in: spec.walls)
        let holeCount = random.next(in: spec.holes)
        let colors = Array(MarbleColor.allCases.prefix(marbleCount))

        var index = 0
        func take(_ count: Int) -> [Cell] {
            defer { index += count }
            return Array(cells[index..<index + count])
        }
        let walls = take(wallCount)
        let cupCells = take(marbleCount)
        let marbleCells = take(marbleCount)
        let holes = take(holeCount)

        return Level(
            width: spec.width,
            height: spec.height,
            walls: walls,
            holes: holes,
            cups: zip(colors, cupCells).map { Cup(color: $0, cell: $1) },
            marbles: zip(colors, marbleCells).map { Marble(color: $0, cell: $1) }
        )
    }
}
