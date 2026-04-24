import Foundation

/// Sudoku 9x9 determinista: mismo seed → mismo tablero.
///
/// Generación:
///   1) construyo un tablero completo válido permutando bandas, stacks, filas
///      dentro de bandas, columnas dentro de stacks, y dígitos, a partir de un
///      "sudoku patrón" canónico.
///   2) pongo `k` celdas a 0 (huecos) con orden determinista, donde `k` depende
///      de `difficulty`.
struct SudokuPuzzle: Equatable {
    /// 81 celdas: 1..9 o 0 (hueco). Sólo lectura para la vista.
    let given: [Int]
    /// Solución completa 1..9.
    let solution: [Int]

    var grid: [[Int]] {
        (0 ..< 9).map { row in Array(given[row * 9 ..< row * 9 + 9]) }
    }

    func isGiven(row: Int, col: Int) -> Bool {
        given[row * 9 + col] != 0
    }
}

enum SudokuDifficulty {
    case easy, medium, hard
    var holes: Int {
        switch self {
        case .easy: return 36
        case .medium: return 48
        case .hard: return 55
        }
    }
}

enum SudokuGenerator {

    /// Tablero canónico válido (una solución concreta de Sudoku).
    /// Lo vamos a permutar con el RNG para lograr variedad determinista.
    private static let canonical: [Int] = {
        // Patrón estándar: fila i → 1..9 rotado en (3*(i%3) + i/3) % 9
        var grid = [Int]()
        grid.reserveCapacity(81)
        for r in 0 ..< 9 {
            for c in 0 ..< 9 {
                let shift = (3 * (r % 3) + r / 3) % 9
                grid.append(((c + shift) % 9) + 1)
            }
        }
        return grid
    }()

    static func make(seed: UInt64, difficulty: SudokuDifficulty = .medium) -> SudokuPuzzle {
        var rng = SeededRandom(seed: seed)
        var solution = canonical

        // Permuto dígitos 1..9
        var digitMap = Array(1...9)
        rng.shuffleInPlace(&digitMap)
        solution = solution.map { digitMap[$0 - 1] }

        // Permuto bandas (grupos de 3 filas) y stacks (grupos de 3 cols)
        permuteBands(&solution, rng: &rng)
        permuteStacks(&solution, rng: &rng)
        // Permuto filas dentro de cada banda, cols dentro de cada stack
        for band in 0 ..< 3 { permuteRowsInBand(&solution, band: band, rng: &rng) }
        for stack in 0 ..< 3 { permuteColsInStack(&solution, stack: stack, rng: &rng) }

        // Tablero de pistas: removemos `difficulty.holes` celdas en orden determinista
        var given = solution
        var positions = Array(0 ..< 81)
        rng.shuffleInPlace(&positions)
        let holes = min(difficulty.holes, 64)
        for i in 0 ..< holes { given[positions[i]] = 0 }

        return SudokuPuzzle(given: given, solution: solution)
    }

    // MARK: Permutaciones

    private static func permuteBands(_ g: inout [Int], rng: inout SeededRandom) {
        var bandOrder = [0, 1, 2]
        rng.shuffleInPlace(&bandOrder)
        let old = g
        for newBand in 0 ..< 3 {
            let src = bandOrder[newBand]
            for rOffset in 0 ..< 3 {
                let srcRow = src * 3 + rOffset
                let dstRow = newBand * 3 + rOffset
                for c in 0 ..< 9 {
                    g[dstRow * 9 + c] = old[srcRow * 9 + c]
                }
            }
        }
    }

    private static func permuteStacks(_ g: inout [Int], rng: inout SeededRandom) {
        var stackOrder = [0, 1, 2]
        rng.shuffleInPlace(&stackOrder)
        let old = g
        for newStack in 0 ..< 3 {
            let src = stackOrder[newStack]
            for cOffset in 0 ..< 3 {
                let srcCol = src * 3 + cOffset
                let dstCol = newStack * 3 + cOffset
                for r in 0 ..< 9 {
                    g[r * 9 + dstCol] = old[r * 9 + srcCol]
                }
            }
        }
    }

    private static func permuteRowsInBand(_ g: inout [Int], band: Int, rng: inout SeededRandom) {
        var order = [0, 1, 2]
        rng.shuffleInPlace(&order)
        let old = g
        for newOffset in 0 ..< 3 {
            let srcRow = band * 3 + order[newOffset]
            let dstRow = band * 3 + newOffset
            for c in 0 ..< 9 {
                g[dstRow * 9 + c] = old[srcRow * 9 + c]
            }
        }
    }

    private static func permuteColsInStack(_ g: inout [Int], stack: Int, rng: inout SeededRandom) {
        var order = [0, 1, 2]
        rng.shuffleInPlace(&order)
        let old = g
        for newOffset in 0 ..< 3 {
            let srcCol = stack * 3 + order[newOffset]
            let dstCol = stack * 3 + newOffset
            for r in 0 ..< 9 {
                g[r * 9 + dstCol] = old[r * 9 + srcCol]
            }
        }
    }
}

/// Verifica si un valor viola alguna de las 3 restricciones (fila/col/caja).
enum SudokuRules {
    static func conflicts(grid: [[Int]], row: Int, col: Int, value: Int) -> Bool {
        guard value >= 1 && value <= 9 else { return false }
        for i in 0 ..< 9 {
            if i != col && grid[row][i] == value { return true }
            if i != row && grid[i][col] == value { return true }
        }
        let boxR = (row / 3) * 3
        let boxC = (col / 3) * 3
        for r in boxR ..< boxR + 3 {
            for c in boxC ..< boxC + 3 {
                if (r != row || c != col) && grid[r][c] == value { return true }
            }
        }
        return false
    }

    static func isSolved(grid: [[Int]]) -> Bool {
        for row in 0 ..< 9 {
            for col in 0 ..< 9 {
                let v = grid[row][col]
                if v == 0 { return false }
                if conflicts(grid: grid, row: row, col: col, value: v) { return false }
            }
        }
        return true
    }
}
