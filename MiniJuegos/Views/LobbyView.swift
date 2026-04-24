import SwiftUI

struct LobbyView: View {
    @EnvironmentObject var coordinator: GameCoordinator

    var body: some View {
        VStack(spacing: 24) {
            Spacer(minLength: 0)

            VStack(spacing: 6) {
                Text("Sala")
                    .font(.caption).foregroundStyle(.secondary)
                Text(coordinator.session?.roomCode ?? "----")
                    .font(.system(size: 56, weight: .heavy, design: .monospaced))
                    .tracking(8)
                    .foregroundStyle(.tint)
            }

            if coordinator.peerName.isEmpty {
                VStack(spacing: 10) {
                    ProgressView()
                    Text("Esperando al otro jugador…")
                        .foregroundStyle(.secondary)
                }
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.green)
                    Text("Conectado con \(coordinator.peerName)")
                        .font(.headline)
                    Button {
                        coordinator.goToPicker()
                    } label: {
                        Text("Elegir juego")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(.tint, in: RoundedRectangle(cornerRadius: 12))
                            .foregroundStyle(.white)
                            .font(.headline)
                    }
                    .padding(.horizontal, 40)
                }
            }

            Spacer()

            Button(role: .destructive) {
                coordinator.leaveRoom()
            } label: {
                Text("Cancelar sala")
            }
            .padding(.bottom)
        }
        .padding()
    }
}

#Preview {
    LobbyView().environmentObject(GameCoordinator())
}
