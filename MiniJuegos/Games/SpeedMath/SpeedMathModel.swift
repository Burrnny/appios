import Foundation

struct MathProblem: Equatable {
    let text: String
    let answer: Int
}

enum SpeedMathGenerator {

    /// Genera 40 operaciones deterministas a partir del seed.
    /// Balanceamos: 10 de suma, 10 resta, 10 multiplicación, 10 división entera.
    static func make(seed: UInt64, count: Int = 40) -> [MathProblem] {
        var rng = SeededRandom(seed: seed)
        var problems: [MathProblem] = []
        let perKind = count / 4

        for _ in 0 ..< perKind {
            let a = rng.intInRange(5 ... 99)
            let b = rng.intInRange(5 ... 99)
            problems.append(MathProblem(text: "\(a) + \(b)", answer: a + b))
        }

        for _ in 0 ..< perKind {
            var a = rng.intInRange(5 ... 99)
            var b = rng.intInRange(1 ... 99)
            if b > a { swap(&a, &b) }
            problems.append(MathProblem(text: "\(a) − \(b)", answer: a - b))
        }

        for _ in 0 ..< perKind {
            let a = rng.intInRange(2 ... 12)
            let b = rng.intInRange(2 ... 12)
            problems.append(MathProblem(text: "\(a) × \(b)", answer: a * b))
        }

        for _ in 0 ..< perKind {
            // Generamos a = b * q para que la división sea entera.
            let b = rng.intInRange(2 ... 12)
            let q = rng.intInRange(2 ... 12)
            let a = b * q
            problems.append(MathProblem(text: "\(a) ÷ \(b)", answer: q))
        }

        // Mezcla final determinista.
        rng.shuffleInPlace(&problems)
        return problems
    }
}
