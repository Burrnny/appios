import SwiftUI

struct CrosswordView: View {
    let seed: UInt64
    @EnvironmentObject var coordinator: GameCoordinator
    @StateObject private var state = CrosswordState()
    @FocusState private var cellFocus: Int?

    var body: some View {
        VStack(spacing: 12) {
            board
                .aspectRatio(1, contentMode: .fit)
            keyboardInput
            clues
            if let w = coordinator.winnerUUID {
                Text(w == coordinator.myUUID ? "¡Ganaste!" : "Ganó \(coordinator.peerName)")
                    .font(.headline)
                    .foregroundStyle(w == coordinator.myUUID ? .green : .orange)
            }
        }
        .padding(.vertical)
        .onAppear { state.start(seed: seed, coordinator: coordinator) }
        .onChange(of: seed) { _, newSeed in state.start(seed: newSeed, coordinator: coordinator) }
    }

    private var board: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let cell = side / 5
            ZStack {
                Rectangle().fill(Color(.secondarySystemBackground))
                VStack(spacing: 0) {
                    ForEach(0 ..< 5, id: \.self) { r in
                        HStack(spacing: 0) {
                            ForEach(0 ..< 5, id: \.self) { c in
                                cellView(r: r, c: c, size: cell)
                            }
                        }
                    }
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func cellView(r: Int, c: Int, size: CGFloat) -> some View {
        let sol = state.puzzle?.solution[r][c] ?? "."
        let isBlack = sol == "."
        let entered = state.entered(r: r, c: c)
        let isCorrect = state.isCorrect(r: r, c: c)
        let selected = state.selected?.0 == r && state.selected?.1 == c
        return ZStack {
            Rectangle()
                .fill(isBlack ? Color.black
                              : selected ? Color.accentColor.opacity(0.30)
                              : Color(.systemBackground))
                .overlay(Rectangle().stroke(Color.gray.opacity(0.4), lineWidth: 0.5))

            if !isBlack, entered != " " {
                Text(String(entered))
                    .font(.system(size: size * 0.55, weight: .bold, design: .rounded))
                    .foregroundStyle(isCorrect ? Color.primary : Color.red)
            }
        }
        .frame(width: size, height: size)
        .contentShape(Rectangle())
        .onTapGesture {
            if !isBlack { state.selected = (r, c) }
        }
    }

    private var keyboardInput: some View {
        VStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(Array("ABCDEFGHIJKLM"), id: \.self) { ch in
                    letterButton(ch)
                }
            }
            HStack(spacing: 4) {
                ForEach(Array("NOPQRSTUVWXYZ"), id: \.self) { ch in
                    letterButton(ch)
                }
                Button { state.backspace() } label: {
                    Image(systemName: "delete.left")
                        .font(.caption.bold())
                        .frame(width: 30, height: 28)
                        .background(Color.red.opacity(0.15),
                                    in: RoundedRectangle(cornerRadius: 4))
                }
            }
        }
        .padding(.horizontal, 4)
    }

    private func letterButton(_ ch: Character) -> some View {
        Button {
            state.input(ch)
        } label: {
            Text(String(ch))
                .font(.caption.bold())
                .frame(width: 22, height: 28)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 4))
        }
    }

    private var clues: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text("Horizontales").font(.headline)
                ForEach(state.cluesAcross, id: \.number) { clue in
                    Text("\(clue.number). \(clue.text)").font(.footnote)
                }
                Text("Verticales").font(.headline).padding(.top, 4)
                ForEach(state.cluesDown, id: \.number) { clue in
                    Text("\(clue.number). \(clue.text)").font(.footnote)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal)
        }
        .frame(maxHeight: 140)
    }
}

@MainActor
final class CrosswordState: ObservableObject {
    @Published private(set) var puzzle: CrosswordPuzzle?
    @Published private var grid: [[Character]] = []
    @Published var selected: (Int, Int)?

    private weak var coordinator: GameCoordinator?
    private var lastSeed: UInt64?

    var cluesAcross: [Clue] {
        (puzzle?.clues ?? []).filter { $0.direction == .across }
    }
    var cluesDown: [Clue] {
        (puzzle?.clues ?? []).filter { $0.direction == .down }
    }

    func start(seed: UInt64, coordinator: GameCoordinator) {
        if lastSeed == seed, puzzle != nil { return }
        self.coordinator = coordinator
        self.lastSeed = seed
        let p = CrosswordPack.pick(seed: seed)
        self.puzzle = p
        self.grid = Array(repeating: Array(repeating: Character(" "), count: 5), count: 5)
        // Las celdas negras no se rellenan; las dejamos como " ".
        self.selected = firstEditable(p: p)
    }

    func entered(r: Int, c: Int) -> Character {
        guard r < grid.count, c < grid[r].count else { return " " }
        return grid[r][c]
    }

    func isCorrect(r: Int, c: Int) -> Bool {
        guard let p = puzzle else { return false }
        let entered = grid[r][c]
        if entered == " " { return true }
        return entered == p.solution[r][c]
    }

    func input(_ ch: Character) {
        guard let sel = selected, let p = puzzle else { return }
        if p.solution[sel.0][sel.1] == "." { return }
        grid[sel.0][sel.1] = ch
        // Avanzar a siguiente celda blanca.
        if let next = nextEditable(from: sel, in: p) {
            selected = next
        }
        updateScoreAndMaybeWin()
    }

    func backspace() {
        guard let sel = selected, let p = puzzle else { return }
        if p.solution[sel.0][sel.1] != "." {
            grid[sel.0][sel.1] = " "
        }
        updateScoreAndMaybeWin()
    }

    private func firstEditable(p: CrosswordPuzzle) -> (Int, Int)? {
        for r in 0 ..< 5 {
            for c in 0 ..< 5 where p.solution[r][c] != "." {
                return (r, c)
            }
        }
        return nil
    }

    private func nextEditable(from pos: (Int, Int), in p: CrosswordPuzzle) -> (Int, Int)? {
        var r = pos.0, c = pos.1 + 1
        while r < 5 {
            while c < 5 {
                if p.solution[r][c] != "." { return (r, c) }
                c += 1
            }
            r += 1
            c = 0
        }
        return nil
    }

    private func updateScoreAndMaybeWin() {
        guard let p = puzzle, let coord = coordinator else { return }
        var ok = 0
        var totalFill = 0
        for r in 0 ..< 5 {
            for c in 0 ..< 5 {
                let s = p.solution[r][c]
                guard s != "." else { continue }
                totalFill += 1
                if grid[r][c] == s { ok += 1 }
            }
        }
        coord.setMyScore(ok)
        if ok == totalFill {
            coord.declareWinner(coord.myUUID)
        }
    }
}
