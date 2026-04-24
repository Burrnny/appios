import SwiftUI

struct SpeedMathView: View {
    let seed: UInt64
    @EnvironmentObject var coordinator: GameCoordinator
    @StateObject private var state = SpeedMathState()

    var body: some View {
        VStack(spacing: 20) {
            timeBar
            if let p = state.currentProblem {
                Text(p.text)
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .padding(.top, 20)

                TextField("Respuesta", text: $state.input)
                    .keyboardType(.numbersAndPunctuation)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 36, weight: .semibold, design: .rounded))
                    .padding(.horizontal)
                    .onSubmit { state.submit() }

                Button("Enviar") { state.submit() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                    .disabled(state.input.isEmpty)

                HStack(spacing: 20) {
                    Label("\(state.correctCount)", systemImage: "checkmark.circle.fill")
                        .foregroundStyle(.green)
                    Label("\(state.wrongCount)", systemImage: "xmark.circle.fill")
                        .foregroundStyle(.red)
                    Text("#\(state.index + 1)/\(state.problems.count)")
                        .foregroundStyle(.secondary)
                }
                .font(.callout)
            } else {
                Text(state.finished ? "¡Tiempo!" : "Cargando…")
                    .font(.title2)
                if let winner = coordinator.winnerUUID {
                    Text(winner == coordinator.myUUID
                         ? "¡Ganaste con \(state.correctCount) puntos!"
                         : "Ganó \(coordinator.peerName)")
                        .font(.headline)
                        .foregroundStyle(winner == coordinator.myUUID ? .green : .orange)
                }
            }
            Spacer()
        }
        .padding()
        .onAppear { state.start(seed: seed, coordinator: coordinator) }
        .onDisappear { state.stopTimer() }
        .onChange(of: seed) { _, newSeed in state.start(seed: newSeed, coordinator: coordinator) }
    }

    private var timeBar: some View {
        VStack(spacing: 4) {
            ProgressView(value: state.remainingFraction)
                .tint(state.remaining < 10 ? .red : .accentColor)
            Text("\(state.remaining) s")
                .font(.headline.monospacedDigit())
                .foregroundStyle(state.remaining < 10 ? .red : .secondary)
        }
    }
}

@MainActor
final class SpeedMathState: ObservableObject {
    @Published var input: String = ""
    @Published private(set) var problems: [MathProblem] = []
    @Published private(set) var index: Int = 0
    @Published private(set) var correctCount: Int = 0
    @Published private(set) var wrongCount: Int = 0
    @Published private(set) var remaining: Int = 60
    @Published private(set) var finished: Bool = false

    private weak var coordinator: GameCoordinator?
    private var timer: Timer?
    private var lastSeed: UInt64?

    var currentProblem: MathProblem? {
        guard !finished, index < problems.count else { return nil }
        return problems[index]
    }

    var remainingFraction: Double {
        Double(remaining) / 60.0
    }

    func start(seed: UInt64, coordinator: GameCoordinator) {
        if lastSeed == seed, !problems.isEmpty { return }
        self.coordinator = coordinator
        self.lastSeed = seed
        self.problems = SpeedMathGenerator.make(seed: seed)
        self.index = 0
        self.correctCount = 0
        self.wrongCount = 0
        self.input = ""
        self.remaining = 60
        self.finished = false
        startTimer()
    }

    func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
    }

    private func tick() {
        guard !finished else { return }
        remaining -= 1
        if remaining <= 0 {
            remaining = 0
            finish()
        }
    }

    private func finish() {
        finished = true
        stopTimer()
        guard let coord = coordinator else { return }
        // El ganador es quien tenga más correctas cuando el timer termina.
        // Como no podemos saber el score del rival en este instante, declaramos
        // ganador si mi score es estrictamente mayor. Empates: sin ganador.
        if correctCount > coord.theirScore {
            coord.declareWinner(coord.myUUID)
        } else if coord.theirScore > correctCount {
            coord.declareWinner(coord.peerUUID)
        }
    }

    func submit() {
        guard let p = currentProblem else { return }
        guard let typed = Int(input.trimmingCharacters(in: .whitespaces)) else { return }
        if typed == p.answer {
            correctCount += 1
            coordinator?.setMyScore(correctCount)
        } else {
            wrongCount += 1
        }
        input = ""
        index += 1
        if index >= problems.count {
            finish()
        }
    }
}
