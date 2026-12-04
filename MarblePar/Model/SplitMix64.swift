import Foundation

/// Our own random generator with a fixed seed. Swift's system generator is not
/// used anywhere in the model, because it does not give the same sequence on
/// every device.
public struct SplitMix64: Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    /// Uniform integer in `0..<bound`, without modulo bias.
    public mutating func next(below bound: Int) -> Int {
        precondition(bound > 0)
        let bound = UInt64(bound)
        let limit = UInt64.max - UInt64.max % bound
        while true {
            let value = next()
            if value < limit { return Int(value % bound) }
        }
    }

    public mutating func next(in range: ClosedRange<Int>) -> Int {
        range.lowerBound + next(below: range.count)
    }

    /// Fisher–Yates shuffle driven by this generator.
    public mutating func shuffle<T>(_ items: inout [T]) {
        guard items.count > 1 else { return }
        for i in stride(from: items.count - 1, to: 0, by: -1) {
            items.swapAt(i, next(below: i + 1))
        }
    }

    /// Mixes several numbers into one seed.
    public static func seed(_ parts: UInt64...) -> UInt64 {
        var generator = SplitMix64(seed: 0x4D41_5242_4C45_5041) // fixed salt
        var result: UInt64 = 0
        for part in parts {
            generator = SplitMix64(seed: generator.next() ^ part)
            result = generator.next()
        }
        return result
    }
}
