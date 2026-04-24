import SwiftUI

struct HomeView: View {
    @EnvironmentObject var coordinator: GameCoordinator
    @FocusState private var codeFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 28) {
                Spacer(minLength: 0)

                VStack(spacing: 8) {
                    Image(systemName: "gamecontroller.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(.tint)
                    Text("MiniJuegos")
                        .font(.largeTitle.bold())
                    Text("4 juegos 1v1, sin internet")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Tu nombre")
                        .font(.caption).foregroundStyle(.secondary)
                    TextField("Jugador", text: $coordinator.playerName)
                        .textFieldStyle(.roundedBorder)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                }
                .padding(.horizontal)

                VStack(spacing: 12) {
                    Button {
                        coordinator.startHosting()
                    } label: {
                        HStack {
                            Image(systemName: "plus.circle.fill")
                            Text("Crear sala")
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.tint, in: RoundedRectangle(cornerRadius: 12))
                        .foregroundStyle(.white)
                        .font(.headline)
                    }

                    HStack {
                        TextField("Código de sala (ej: K7QF)",
                                  text: $coordinator.joinCodeInput)
                            .textFieldStyle(.roundedBorder)
                            .textInputAutocapitalization(.characters)
                            .autocorrectionDisabled()
                            .focused($codeFocused)
                            .onChange(of: coordinator.joinCodeInput) { _, new in
                                coordinator.joinCodeInput = RoomCode.normalize(new)
                            }

                        Button("Unirse") {
                            codeFocused = false
                            coordinator.joinWithCode(coordinator.joinCodeInput)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!RoomCode.isValid(coordinator.joinCodeInput))
                    }
                }
                .padding(.horizontal)

                Spacer()

                Text("Requiere Bluetooth y Wi-Fi encendidos.\nAmbos dispositivos deben estar cerca.")
                    .font(.footnote)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                    .padding(.bottom)
            }
            .navigationBarHidden(true)
        }
    }
}

#Preview {
    HomeView().environmentObject(GameCoordinator())
}
