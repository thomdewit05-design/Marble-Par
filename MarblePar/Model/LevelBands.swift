import Foundation

/// The level curve: what each level number asks of the generator.
///
/// Phase 1 covers the bands that need no special elements (levels 1 to 20).
/// The later bands arrive together with their elements.
public enum LevelBands {

    /// The highest level number this version of the model can build.
    public static let lastSupportedLevel = 20

    public static func spec(forLevel number: Int) -> LevelSpec? {
        switch number {
        case 1:
            // One swipe, so the hand on level 1 can show it once.
            return LevelSpec(width: 5, height: 5, marbles: 1...1, par: 1...1, walls: 1...3)
        case 2...3:
            return LevelSpec(width: 5, height: 5, marbles: 1...1, par: 2...2, walls: 2...4)
        case 4...5:
            // Second colour: from here on a wrong cup exists.
            return LevelSpec(width: 5, height: 6, marbles: 2...2, par: 2...2, walls: 2...4)
        case 6...8:
            return LevelSpec(width: 5, height: 6, marbles: 2...2, par: 3...3, walls: 2...5, traps: 1...4)
        case 9, 11:
            // Level 9 introduces the hole; level 11 is the breather after 10.
            return LevelSpec(width: 6, height: 7, marbles: 2...2, par: 4...4, walls: 3...6, holes: 1...1, traps: 1...4)
        case 10:
            // Every tenth level is a step harder than its neighbours.
            return LevelSpec(width: 6, height: 7, marbles: 3...3, par: 5...5, walls: 3...6, holes: 1...2, traps: 2...8)
        case 12...15:
            // Level 12 is the first one that really pushes back.
            return LevelSpec(width: 6, height: 7, marbles: 3...3, par: 5...5, walls: 3...6, holes: 1...2, traps: 2...8)
        case 16...19:
            return LevelSpec(width: 6, height: 7, marbles: 3...3, par: 5...6, walls: 3...7, holes: 2...3, traps: 3...10)
        case 20:
            return LevelSpec(width: 6, height: 7, marbles: 3...3, par: 6...6, walls: 3...7, holes: 2...3, traps: 5...14)
        default:
            return nil
        }
    }

    /// The fixed seed of a numbered level.
    public static func seed(forLevel number: Int) -> UInt64 {
        SplitMix64.seed(LevelGenerator.version, UInt64(number))
    }

    public static func level(_ number: Int) -> Level? {
        guard let spec = spec(forLevel: number) else { return nil }
        return LevelGenerator.generate(spec: spec, seed: seed(forLevel: number), number: number)
    }
}
