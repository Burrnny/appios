import SwiftUI

struct GamePickerView: View {
    @EnvironmentObject var coordinator: GameCoordinator

    var body: some View {
        NavigationStack {
            VStack {
                List {
                    Section {
                        HStack {
                            Image(systemName: "person.2.fill")
                            VStack(alignment: .leading) {
                                Text("Vos")
                                    .font(.caption).foregroundStyle(.secondary)
                                Text(coordinator.playerName).font(.headline)
                            }
                            Spacer()
                            VStack(alignment: .trailing) {
                                Text("Rival")
                                    .font(.caption).foregroundStyle(.secondary)
                                Text(coordinator.peerName.isEmpty ? "—" : coordinator.peerName)
                                    .font(.headline)
                            }
                        }
                    }

                    Section("Elegí un juego") {
                        ForEach(GameType.allCases) { game in
                            Button {
                                coordinator.proposeGame(game)
                            } label: {
                                HStack(spacing: 14) {
                                    Image(systemName: game.systemImage)
                                        .font(.title2)
                                        .frame(width: 40)
                                        .foregroundStyle(.tint)
                                    VStack(alignment: .leading) {
                                        Text(game.displayName).font(.headline)
                                            .foregroundStyle(.primary)
                                        Text(game.subtitle)
                                            .font(.subheadline)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }
                }
                .listStyle(.insetGrouped)
            }
            .navigationTitle("Juegos")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Salir", role: .destructive) {
                        coordinator.leaveRoom()
                    }
                }
            }
        }
    }
}

#Preview {
    GamePickerView().environmentObject(GameCoordinator())
}
