import Foundation

/// PRNG determinista basado en splitmix64.
/// Mismo `seed` → misma secuencia → mismo puzzle en ambos peers.
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E3779B97F4A7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B5
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func intInRange(_ range: Range<Int>) -> Int {
        precondition(range.lowerBound < range.upperBound, "rango vacío")
        let span = UInt64(range.upperBound - range.lowerBound)
        return range.lowerBound + Int(next() % span)
    }

    mutating func intInRange(_ range: ClosedRange<Int>) -> Int {
        return intInRange(range.lowerBound ..< (range.upperBound + 1))
    }

    mutating func shuffleInPlace<T>(_ array: inout [T]) {
        guard array.count > 1 else { return }
        for i in stride(from: array.count - 1, through: 1, by: -1) {
            let j = intInRange(0 ... i)
            array.swapAt(i, j)
        }
    }
}

enum SeedFactory {
    /// Devuelve una seed no-cero basada en tiempo y UUID, mezclada con splitmix64.
    static func random() -> UInt64 {
        var raw = UInt64(Date().timeIntervalSince1970 * 1_000_000)
        raw ^= UInt64(UInt32.random(in: 0 ... .max))
        var rng = SeededRandom(seed: raw == 0 ? 1 : raw)
        return rng.next()
    }
}
