import SwiftUI

/// Envuelve cada juego: marcador arriba, contenido del juego en el medio,
/// controles de reinicio/salida abajo.
struct GameContainerView: View {
    @EnvironmentObject var coordinator: GameCoordinator

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScoreBar()

                Divider()

                gameContent
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal)

                Divider()

                restartFooter
                    .padding()
            }
            .navigationTitle(coordinator.currentGame?.displayName ?? "Juego")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Juegos") { coordinator.backToPicker() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Salir", role: .destructive) { coordinator.leaveRoom() }
                }
            }
        }
    }

    @ViewBuilder
    private var gameContent: some View {
        if let game = coordinator.currentGame, let seed = coordinator.currentSeed {
            switch game {
            case .sudoku:
                SudokuView(seed: seed)
            case .wordSearch:
                WordSearchView(seed: seed)
            case .speedMath:
                SpeedMathView(seed: seed)
            case .crossword:
                CrosswordView(seed: seed)
            }
        } else {
            Text("Sin juego activo").foregroundStyle(.secondary)
        }
    }

    private var restartFooter: some View {
        HStack(spacing: 12) {
            if coordinator.iRequestedRestart {
                Button {
                    coordinator.cancelRestart()
                } label: {
                    Label("Cancelar pedido", systemImage: "xmark.circle")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            } else {
                Button {
                    coordinator.requestRestart()
                } label: {
                    Label("Pedir reinicio", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            if coordinator.theyRequestedRestart && !coordinator.iRequestedRestart {
                Text("El rival pidió reiniciar")
                    .font(.caption)
                    .foregroundStyle(.orange)
            } else if coordinator.iRequestedRestart && !coordinator.theyRequestedRestart {
                Text("Esperando al rival…")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct ScoreBar: View {
    @EnvironmentObject var coordinator: GameCoordinator

    var body: some View {
        HStack {
            scoreCard(name: coordinator.playerName.isEmpty ? "Vos" : coordinator.playerName,
                      score: coordinator.myScore,
                      highlight: true)
            Spacer()
            Image(systemName: "bolt.horizontal")
                .foregroundStyle(.secondary)
            Spacer()
            scoreCard(name: coordinator.peerName.isEmpty ? "Rival" : coordinator.peerName,
                      score: coordinator.theirScore,
                      highlight: false)
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
    }

    private func scoreCard(name: String, score: Int, highlight: Bool) -> some View {
        VStack(alignment: highlight ? .leading : .trailing, spacing: 2) {
            Text(name)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text("\(score)")
                .font(.title2.bold())
                .foregroundStyle(highlight ? Color.accentColor : Color.primary)
        }
    }
}

#Preview {
    GameContainerView().environmentObject(GameCoordinator())
}
