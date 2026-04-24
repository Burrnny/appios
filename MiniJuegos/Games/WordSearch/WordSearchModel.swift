import Foundation

/// Sopa de letras 10x10 determinista.
/// - Elige N palabras del diccionario con RNG sembrado.
/// - Intenta colocarlas en direcciones H/V/diagonales.
/// - Rellena huecos con letras aleatorias (también determinista).
struct WordSearchPuzzle {
    let size: Int = 10
    let grid: [[Character]]        // 10x10
    let words: [PlacedWord]        // con posición y dirección
}

struct PlacedWord: Equatable {
    let word: String
    let startRow: Int
    let startCol: Int
    let direction: Direction
}

enum Direction: CaseIterable, Equatable {
    case east, south, southEast, northEast
    var dRow: Int {
        switch self {
        case .east: return 0
        case .south: return 1
        case .southEast: return 1
        case .northEast: return -1
        }
    }
    var dCol: Int {
        switch self {
        case .east: return 1
        case .south: return 0
        case .southEast: return 1
        case .northEast: return 1
        }
    }
}

enum WordSearchGenerator {

    /// Diccionario corto en español, letras A-Z (sin Ñ por simplicidad).
    static let dictionary: [String] = [
        "CASA", "PERRO", "GATO", "SOL", "LUNA", "MAR", "CIELO",
        "PLAYA", "ROJO", "VERDE", "AZUL", "MESA", "SILLA", "LIBRO",
        "PAPEL", "AGUA", "FUEGO", "TIERRA", "AIRE", "FLOR",
        "ARBOL", "HOJA", "RIO", "LAGO", "NUBE", "ESTRELLA",
        "PAN", "LECHE", "QUESO", "CAFE", "DULCE", "JUGO",
        "NOCHE", "DIA", "TARDE", "AMIGO", "CAMPO", "CIUDAD",
        "PIEDRA", "NIEVE", "LLUVIA", "VIENTO"
    ]

    static func make(seed: UInt64) -> WordSearchPuzzle {
        var rng = SeededRandom(seed: seed)
        let size = 10

        // Elegimos ~6 palabras, shuffled.
        var pool = dictionary.filter { $0.count <= size }
        rng.shuffleInPlace(&pool)
        let target = 6
        let candidates = Array(pool.prefix(min(target * 3, pool.count)))

        var grid = Array(repeating: Array(repeating: Character(" "), count: size), count: size)
        var placed: [PlacedWord] = []

        for word in candidates {
            if placed.count >= target { break }
            let chars = Array(word)
            var dirs = Direction.allCases
            rng.shuffleInPlace(&dirs)

            var slots: [(Int, Int, Direction)] = []
            for dir in dirs {
                for r in 0 ..< size {
                    for c in 0 ..< size {
                        let endR = r + dir.dRow * (chars.count - 1)
                        let endC = c + dir.dCol * (chars.count - 1)
                        if endR < 0 || endR >= size || endC < 0 || endC >= size { continue }
                        // ¿Cabe sin chocar?
                        var ok = true
                        for (i, ch) in chars.enumerated() {
                            let rr = r + dir.dRow * i
                            let cc = c + dir.dCol * i
                            let cur = grid[rr][cc]
                            if cur != " " && cur != ch { ok = false; break }
                        }
                        if ok { slots.append((r, c, dir)) }
                    }
                }
            }
            guard !slots.isEmpty else { continue }
            rng.shuffleInPlace(&slots)
            let (r, c, dir) = slots[0]
            for (i, ch) in chars.enumerated() {
                let rr = r + dir.dRow * i
                let cc = c + dir.dCol * i
                grid[rr][cc] = ch
            }
            placed.append(PlacedWord(word: word, startRow: r, startCol: c, direction: dir))
        }

        // Relleno huecos con letras A-Z deterministas
        let az = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        for r in 0 ..< size {
            for c in 0 ..< size {
                if grid[r][c] == " " {
                    grid[r][c] = az[rng.intInRange(0 ..< az.count)]
                }
            }
        }

        return WordSearchPuzzle(grid: grid, words: placed)
    }
}
