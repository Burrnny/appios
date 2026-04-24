import SwiftUI

struct WordSearchView: View {
    let seed: UInt64
    @EnvironmentObject var coordinator: GameCoordinator
    @StateObject private var state = WordSearchState()

    var body: some View {
        VStack(spacing: 10) {
            wordList
            board
                .aspectRatio(1, contentMode: .fit)

            if let w = coordinator.winnerUUID {
                Text(w == coordinator.myUUID ? "¡Ganaste!" : "Ganó \(coordinator.peerName)")
                    .font(.headline)
                    .foregroundStyle(w == coordinator.myUUID ? .green : .orange)
            } else {
                Text("Arrastrá de la primera a la última letra")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical)
        .onAppear { state.start(seed: seed, coordinator: coordinator) }
        .onChange(of: seed) { _, newSeed in state.start(seed: newSeed, coordinator: coordinator) }
    }

    private var wordList: some View {
        let words = state.puzzle?.words.map { $0.word } ?? []
        return VStack(alignment: .leading) {
            FlowLayout(spacing: 8) {
                ForEach(words, id: \.self) { w in
                    Text(w)
                        .font(.callout)
                        .strikethrough(state.foundWords.contains(w))
                        .foregroundStyle(state.foundWords.contains(w) ? .secondary : .primary)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .background(Color(.secondarySystemBackground),
                                    in: Capsule())
                }
            }
        }
        .padding(.horizontal)
    }

    private var board: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let cell = side / 10
            ZStack {
                Rectangle().fill(Color(.secondarySystemBackground))
                VStack(spacing: 0) {
                    ForEach(0 ..< 10, id: \.self) { r in
                        HStack(spacing: 0) {
                            ForEach(0 ..< 10, id: \.self) { c in
                                cellView(row: r, col: c, size: cell)
                            }
                        }
                    }
                }
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0)
                .onChanged { value in
                    let origin = CGPoint(x: (geo.size.width - side) / 2,
                                         y: (geo.size.height - side) / 2)
                    let p = CGPoint(x: value.location.x - origin.x,
                                    y: value.location.y - origin.y)
                    let c = Int(p.x / cell)
                    let r = Int(p.y / cell)
                    guard (0..<10).contains(r), (0..<10).contains(c) else { return }
                    state.dragUpdate(row: r, col: c)
                }
                .onEnded { _ in state.dragEnded() }
            )
        }
    }

    private func cellView(row: Int, col: Int, size: CGFloat) -> some View {
        let char = state.puzzle?.grid[row][col] ?? " "
        let inDrag = state.isInDrag(row: row, col: col)
        let inFound = state.isInFound(row: row, col: col)
        return ZStack {
            Rectangle()
                .fill(inFound ? Color.green.opacity(0.30)
                    : (inDrag ? Color.accentColor.opacity(0.30)
                              : Color(.systemBackground)))
                .overlay(Rectangle().stroke(Color.gray.opacity(0.3), lineWidth: 0.5))
            Text(String(char))
                .font(.system(size: size * 0.55, weight: .semibold, design: .rounded))
        }
        .frame(width: size, height: size)
    }
}

@MainActor
final class WordSearchState: ObservableObject {
    @Published private(set) var puzzle: WordSearchPuzzle?
    @Published private(set) var foundWords: Set<String> = []

    // Celdas marcadas como "dentro de una palabra encontrada"
    @Published private(set) var foundCells: Set<Int> = []   // codificado r*10+c

    // Drag en curso
    @Published private(set) var dragStart: (Int, Int)?
    @Published private(set) var dragEnd: (Int, Int)?

    private weak var coordinator: GameCoordinator?
    private var lastSeed: UInt64?

    func start(seed: UInt64, coordinator: GameCoordinator) {
        if lastSeed == seed, puzzle != nil { return }
        self.coordinator = coordinator
        self.lastSeed = seed
        self.puzzle = WordSearchGenerator.make(seed: seed)
        self.foundWords = []
        self.foundCells = []
        self.dragStart = nil
        self.dragEnd = nil
    }

    func isInDrag(row: Int, col: Int) -> Bool {
        guard let start = dragStart, let end = dragEnd else { return false }
        return pathCells(from: start, to: end).contains(where: { $0.0 == row && $0.1 == col })
    }

    func isInFound(row: Int, col: Int) -> Bool {
        foundCells.contains(row * 10 + col)
    }

    func dragUpdate(row: Int, col: Int) {
        if dragStart == nil {
            dragStart = (row, col)
        }
        dragEnd = (row, col)
    }

    func dragEnded() {
        defer {
            dragStart = nil
            dragEnd = nil
        }
        guard let p = puzzle,
              let s = dragStart,
              let e = dragEnd,
              !(s.0 == e.0 && s.1 == e.1) else { return }

        let cells = pathCells(from: s, to: e)
        guard !cells.isEmpty else { return }

        let word = String(cells.map { p.grid[$0.0][$0.1] })
        let reversed = String(word.reversed())

        let expected = Set(p.words.map { $0.word })
        let matched: String?
        if expected.contains(word) { matched = word }
        else if expected.contains(reversed) { matched = reversed }
        else { matched = nil }

        guard let found = matched, !foundWords.contains(found) else { return }

        foundWords.insert(found)
        for (r, c) in cells { foundCells.insert(r * 10 + c) }

        coordinator?.setMyScore(foundWords.count)
        if foundWords.count == p.words.count {
            coordinator?.declareWinner(coordinator!.myUUID)
        }
    }

    /// Si (s, e) forma una recta (H/V/diagonal), devolvemos las celdas en orden; si no, [].
    private func pathCells(from s: (Int, Int), to e: (Int, Int)) -> [(Int, Int)] {
        let dr = e.0 - s.0
        let dc = e.1 - s.1
        let adr = abs(dr), adc = abs(dc)
        if !(dr == 0 || dc == 0 || adr == adc) { return [] }
        let steps = max(adr, adc)
        let stepR = dr == 0 ? 0 : dr / adr
        let stepC = dc == 0 ? 0 : dc / adc
        var out: [(Int, Int)] = []
        for i in 0 ... steps {
            out.append((s.0 + stepR * i, s.1 + stepC * i))
        }
        return out
    }
}

// Layout auxiliar: un FlowLayout simple para la lista de palabras.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxRowWidth: CGFloat = 0
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > maxWidth, x > 0 {
                maxRowWidth = max(maxRowWidth, x - spacing)
                x = 0
                y += rowHeight + spacing
                rowHeight = 0
            }
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
        maxRowWidth = max(maxRowWidth, x - spacing)
        return CGSize(width: maxRowWidth, height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        let maxX = bounds.maxX
        for sub in subviews {
            let size = sub.sizeThatFits(.unspecified)
            if x + size.width > maxX, x > bounds.minX {
                x = bounds.minX
                y += rowHeight + spacing
                rowHeight = 0
            }
            sub.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
