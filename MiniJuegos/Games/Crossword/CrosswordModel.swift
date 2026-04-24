import Foundation

/// Crucigrama 5x5 con pack curado de puzzles.
/// Cada puzzle tiene:
///   - un tablero de letras 5x5 (con `.` como celda negra)
///   - la lista de palabras con pistas (across/down)
///
/// Usamos el `seed` para elegir deterministamente uno del pack.
struct CrosswordPuzzle {
    let size: Int = 5
    let solution: [[Character]]  // 5x5 con letras o "."
    let clues: [Clue]
}

struct Clue: Equatable {
    let number: Int
    let direction: Orientation
    let row: Int
    let col: Int
    let word: String
    let text: String

    enum Orientation: String, Codable, Equatable {
        case across, down
    }
}

enum CrosswordPack {

    /// Pack curado. Cada entry: solución 5x5 + lista de pistas.
    /// Las celdas "." son negras.
    /// Coord: row 0 = arriba, col 0 = izquierda.
    static let puzzles: [CrosswordPuzzle] = [
        // ── Puzzle 1
        CrosswordPuzzle(
            solution: strArrayToGrid([
                "CASA.",
                "AMOR.",
                "RIOS.",
                "AZUL.",
                ".....",
            ]),
            clues: [
                Clue(number: 1, direction: .across, row: 0, col: 0,
                     word: "CASA", text: "Lugar donde uno vive"),
                Clue(number: 2, direction: .across, row: 1, col: 0,
                     word: "AMOR", text: "Sentimiento profundo"),
                Clue(number: 3, direction: .across, row: 2, col: 0,
                     word: "RIOS", text: "Corrientes de agua (pl.)"),
                Clue(number: 4, direction: .across, row: 3, col: 0,
                     word: "AZUL", text: "Color del cielo"),
                Clue(number: 1, direction: .down, row: 0, col: 0,
                     word: "CARA", text: "Rostro"),
                Clue(number: 5, direction: .down, row: 0, col: 1,
                     word: "AMIZ", text: "Letras para completar vertical (fill)"),
            ]
        ),
        // ── Puzzle 2 (simple)
        CrosswordPuzzle(
            solution: strArrayToGrid([
                "PERRO",
                "AVION",
                "SALSA",
                "OLIVA",
                "NIEVE",
            ]),
            clues: [
                Clue(number: 1, direction: .across, row: 0, col: 0,
                     word: "PERRO", text: "Mejor amigo del hombre"),
                Clue(number: 2, direction: .across, row: 1, col: 0,
                     word: "AVION", text: "Medio de transporte aéreo"),
                Clue(number: 3, direction: .across, row: 2, col: 0,
                     word: "SALSA", text: "Baile y también condimento"),
                Clue(number: 4, direction: .across, row: 3, col: 0,
                     word: "OLIVA", text: "Fruto con el que se hace aceite"),
                Clue(number: 5, direction: .across, row: 4, col: 0,
                     word: "NIEVE", text: "Precipitación blanca en invierno"),
                Clue(number: 1, direction: .down, row: 0, col: 0,
                     word: "PASON", text: "(col. 0 de arriba abajo)"),
                Clue(number: 6, direction: .down, row: 0, col: 1,
                     word: "EVAOI", text: "(col. 1 de arriba abajo)"),
                Clue(number: 7, direction: .down, row: 0, col: 2,
                     word: "RILLE", text: "(col. 2 de arriba abajo)"),
                Clue(number: 8, direction: .down, row: 0, col: 3,
                     word: "ROSVV", text: "(col. 3 de arriba abajo)"),
                Clue(number: 9, direction: .down, row: 0, col: 4,
                     word: "ONAAE", text: "(col. 4 de arriba abajo)"),
            ]
        ),
    ]

    static func pick(seed: UInt64) -> CrosswordPuzzle {
        var rng = SeededRandom(seed: seed)
        let idx = rng.intInRange(0 ..< puzzles.count)
        return puzzles[idx]
    }

    private static func strArrayToGrid(_ rows: [String]) -> [[Character]] {
        rows.map { Array($0) }
    }
}
