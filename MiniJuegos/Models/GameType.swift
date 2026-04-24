import Foundation

enum GameType: String, Codable, CaseIterable, Identifiable {
    case sudoku
    case wordSearch
    case speedMath
    case crossword

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .sudoku:     return "Sudoku"
        case .wordSearch: return "Sopa de Letras"
        case .speedMath:  return "Velocidad Mental"
        case .crossword:  return "Crucigrama"
        }
    }

    var subtitle: String {
        switch self {
        case .sudoku:     return "9x9 con seed compartida"
        case .wordSearch: return "10x10, palabras en español"
        case .speedMath:  return "40 operaciones en 60s"
        case .crossword:  return "Pack curado 5x5"
        }
    }

    var systemImage: String {
        switch self {
        case .sudoku:     return "square.grid.3x3"
        case .wordSearch: return "textformat.abc"
        case .speedMath:  return "bolt.fill"
        case .crossword:  return "square.grid.3x3.topleft.filled"
        }
    }
}
