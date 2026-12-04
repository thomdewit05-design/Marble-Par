import XCTest
@testable import MarbleParModel

final class GeneratorTests: XCTestCase {

    func testSplitMix64MatchesTheReferenceSequence() {
        var zero = SplitMix64(seed: 0)
        XCTAssertEqual(zero.next(), 0xE220_A839_7B1D_CDAF)
        XCTAssertEqual(zero.next(), 0x6E78_9E6A_A1B9_65F4)
        XCTAssertEqual(zero.next(), 0x06C4_5D18_8009_454F)

        var other = SplitMix64(seed: 1_234_567)
        XCTAssertEqual(other.next(), 6_457_827_717_110_365_317)
        XCTAssertEqual(other.next(), 3_203_168_211_198_807_973)
    }

    func testBoundedNumbersStayInRange() {
        var random = SplitMix64(seed: 42)
        for _ in 0..<10_000 {
            XCTAssertTrue((3...7).contains(random.next(in: 3...7)))
        }
    }

    /// Every numbered level is solvable in exactly its par.
    func testEveryNumberedLevelIsSolvableInExactlyItsPar() throws {
        for number in 1...LevelBands.lastSupportedLevel {
            let spec = try XCTUnwrap(LevelBands.spec(forLevel: number))
            let level = try XCTUnwrap(LevelBands.level(number), "level \(number) could not be generated")
            XCTAssertTrue(level.isValid, "level \(number)")
            XCTAssertEqual(level.number, number)
            XCTAssertEqual(level.width, spec.width)
            XCTAssertEqual(level.height, spec.height)
            XCTAssertTrue(spec.marbles.contains(level.marbles.count), "level \(number)")
            XCTAssertTrue(spec.par.contains(level.par), "level \(number)")
            XCTAssertTrue(spec.traps.contains(level.trapCount), "level \(number)")
            XCTAssertTrue(spec.holes.contains(level.holes.count), "level \(number)")

            let moves = try XCTUnwrap(Solver.solve(level).moves)
            XCTAssertEqual(moves.count, level.par, "level \(number)")
            XCTAssertEqual(play(moves, in: level).outcome, .won, "level \(number)")
            XCTAssertFalse(anyShorterWin(in: level, than: level.par), "level \(number) can be beaten under par")
        }
    }

    func testTheFirstEightLevelsTakeOneToThreeSwipes() throws {
        for number in 1...8 {
            let level = try XCTUnwrap(LevelBands.level(number))
            XCTAssertTrue((1...3).contains(level.par), "level \(number) has par \(level.par)")
            XCTAssertTrue(level.holes.isEmpty)
        }
        XCTAssertEqual(LevelBands.level(1)?.par, 1)
        XCTAssertFalse(try XCTUnwrap(LevelBands.level(9)).holes.isEmpty)
    }

    func testTheSameSeedAlwaysGivesTheSameLevel() throws {
        for number in [1, 5, 9, 14, 20] {
            XCTAssertEqual(LevelBands.level(number), LevelBands.level(number))
        }
        let spec = try XCTUnwrap(LevelBands.spec(forLevel: 12))
        for seed: UInt64 in [0, 1, 20_261_204, .max] {
            let first = LevelGenerator.generate(spec: spec, seed: seed)
            XCTAssertNotNil(first)
            XCTAssertEqual(first, LevelGenerator.generate(spec: spec, seed: seed))
        }
        XCTAssertNotEqual(
            LevelGenerator.generate(spec: spec, seed: 1),
            LevelGenerator.generate(spec: spec, seed: 2)
        )
    }

    /// Pins one level, so a change that alters the generator's output on any
    /// platform is caught. Update it together with `LevelGenerator.version`.
    func testLevelOneIsPinned() throws {
        let level = try XCTUnwrap(LevelBands.level(1))
        XCTAssertEqual(level, Self.pinnedLevelOne)
    }

    /// Many seeds per band: whatever comes out is solvable in exactly its par.
    func testRandomSeedsGiveSolvableLevels() throws {
        for number in [1, 3, 5, 8, 9, 10, 15, 18, 20] {
            let spec = try XCTUnwrap(LevelBands.spec(forLevel: number))
            for seed in 0..<12 {
                let level = try XCTUnwrap(
                    LevelGenerator.generate(spec: spec, seed: SplitMix64.seed(UInt64(number), UInt64(seed))),
                    "band of level \(number), seed \(seed)"
                )
                XCTAssertTrue(level.isValid)
                let moves = try XCTUnwrap(Solver.solve(level).moves)
                XCTAssertEqual(moves.count, level.par)
                XCTAssertTrue(spec.par.contains(level.par))
                XCTAssertEqual(play(moves, in: level).outcome, .won)
                XCTAssertFalse(anyShorterWin(in: level, than: level.par))
            }
        }
    }

    func testImpossibleSpecGivesNoLevel() {
        // One marble on an empty 2 × 2 board can never need 9 swipes.
        let spec = LevelSpec(width: 2, height: 2, marbles: 1...1, par: 9...9, walls: 0...0)
        XCTAssertNil(LevelGenerator.generate(spec: spec, seed: 7, maxAttempts: 200))
    }

    func testLevelsSurviveJSON() throws {
        let levels = try [1, 9, 20].map { try XCTUnwrap(LevelBands.level($0)) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(levels)
        XCTAssertEqual(try JSONDecoder().decode([Level].self, from: data), levels)
    }

    static let pinnedLevelOne = Level(
        number: 1,
        seed: 10_087_743_254_826_805_578,
        width: 5,
        height: 5,
        walls: [Cell(x: 0, y: 2)],
        cups: [Cup(color: .red, cell: Cell(x: 4, y: 0))],
        marbles: [Marble(color: .red, cell: Cell(x: 1, y: 0))],
        par: 1,
        trapCount: 0
    )
}
