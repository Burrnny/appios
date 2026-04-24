import SwiftUI

struct SudokuView: View {
    let seed: UInt64
    @EnvironmentObject var coordinator: GameCoordinator
    @StateObject private var state = SudokuState()

    var body: some View {
        VStack(spacing: 12) {
            board
            numberPad
            if let w = coordinator.winnerUUID {
                Text(w == coordinator.myUUID ? "¡Ganaste!" : "Ganó \(coordinator.peerName)")
                    .font(.headline)
                    .foregroundStyle(w == coordinator.myUUID ? .green : .orange)
            } else {
                Text("Celdas correctas: \(state.correctCount)/\(state.totalToFill)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical)
        .onAppear { state.start(seed: seed, coordinator: coordinator) }
        .onChange(of: seed) { _, newSeed in state.start(seed: newSeed, coordinator: coordinator) }
    }

    // MARK: Pieces

    private var board: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let cell = side / 9
            ZStack {
                // Grid background
                Rectangle().fill(Color(.secondarySystemBackground))

                // Celdas
                VStack(spacing: 0) {
                    ForEach(0 ..< 9, id: \.self) { r in
                        HStack(spacing: 0) {
                            ForEach(0 ..< 9, id: \.self) { c in
                                cellView(row: r, col: c, size: cell)
                            }
                        }
                    }
                }

                // Líneas de subcuadros 3x3 (overlay)
                gridLines(side: side)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
    }

    private func cellView(row: Int, col: Int, size: CGFloat) -> some View {
        let puzzle = state.puzzle
        let value = state.value(row: row, col: col)
        let isGiven = puzzle?.isGiven(row: row, col: col) ?? false
        let isSelected = state.selected?.row == row && state.selected?.col == col
        let hasConflict = state.hasConflict(row: row, col: col)

        return ZStack {
            Rectangle()
                .fill(isSelected ? Color.accentColor.opacity(0.25)
                                  : (Color(.systemBackground)))
                .overlay(Rectangle().stroke(Color.gray.opacity(0.3), lineWidth: 0.5))
            if value != 0 {
                Text("\(value)")
                    .font(.system(size: size * 0.55, weight: isGiven ? .bold : .regular))
                    .foregroundStyle(hasConflict ? Color.red
                                     : (isGiven ? Color.primary : Color.accentColor))
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .onTapGesture {
            if !isGiven { state.selected = .init(row: row, col: col) }
        }
    }

    private func gridLines(side: CGFloat) -> some View {
        let step = side / 9
        return ZStack {
            // Líneas verticales
            ForEach(0 ... 9, id: \.self) { i in
                let thick: CGFloat = (i % 3 == 0) ? 2 : 0
                if thick > 0 {
                    Rectangle()
                        .fill(Color.primary)
                        .frame(width: thick, height: side)
                        .position(x: step * CGFloat(i), y: side / 2)
                }
            }
            ForEach(0 ... 9, id: \.self) { i in
                let thick: CGFloat = (i % 3 == 0) ? 2 : 0
                if thick > 0 {
                    Rectangle()
                        .fill(Color.primary)
                        .frame(width: side, height: thick)
                        .position(x: side / 2, y: step * CGFloat(i))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private var numberPad: some View {
        HStack(spacing: 6) {
            ForEach(1 ... 9, id: \.self) { n in
                Button { state.input(n) } label: {
                    Text("\(n)")
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(.tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
                }
                .disabled(state.selected == nil)
            }
            Button { state.erase() } label: {
                Image(systemName: "delete.left")
                    .font(.title2)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color.red.opacity(0.15), in: RoundedRectangle(cornerRadius: 8))
            }
            .disabled(state.selected == nil)
        }
        .padding(.horizontal)
    }
}

@MainActor
final class SudokuState: ObservableObject {
    struct Coord: Equatable { let row: Int; let col: Int }

    @Published private(set) var puzzle: SudokuPuzzle?
    @Published private(set) var current: [[Int]] = []
    @Published var selected: Coord?

    private weak var coordinator: GameCoordinator?
    private var lastSeed: UInt64?

    func start(seed: UInt64, coordinator: GameCoordinator) {
        if lastSeed == seed, puzzle != nil { return }
        self.coordinator = coordinator
        self.lastSeed = seed
        let p = SudokuGenerator.make(seed: seed, difficulty: .medium)
        self.puzzle = p
        self.current = p.grid
        self.selected = nil
    }

    func value(row: Int, col: Int) -> Int {
        guard row < current.count, col < current[row].count else { return 0 }
        return current[row][col]
    }

    func hasConflict(row: Int, col: Int) -> Bool {
        guard let v = puzzle, !v.isGiven(row: row, col: col) else { return false }
        let cell = current[row][col]
        if cell == 0 { return false }
        return SudokuRules.conflicts(grid: current, row: row, col: col, value: cell)
    }

    func input(_ n: Int) {
        guard let sel = selected, let p = puzzle else { return }
        if p.isGiven(row: sel.row, col: sel.col) { return }
        current[sel.row][sel.col] = n
        updateScoreAndMaybeWin()
    }

    func erase() {
        guard let sel = selected, let p = puzzle else { return }
        if p.isGiven(row: sel.row, col: sel.col) { return }
        current[sel.row][sel.col] = 0
        updateScoreAndMaybeWin()
    }

    var totalToFill: Int {
        guard let p = puzzle else { return 0 }
        return p.given.filter { $0 == 0 }.count
    }

    var correctCount: Int {
        guard let p = puzzle else { return 0 }
        var ok = 0
        for r in 0 ..< 9 {
            for c in 0 ..< 9 {
                if p.isGiven(row: r, col: c) { continue }
                if current[r][c] != 0 && current[r][c] == p.solution[r * 9 + c] {
                    ok += 1
                }
            }
        }
        return ok
    }

    private func updateScoreAndMaybeWin() {
        guard let coord = coordinator else { return }
        let ok = correctCount
        coord.setMyScore(ok)
        if SudokuRules.isSolved(grid: current) {
            coord.declareWinner(coord.myUUID)
        }
    }
}
