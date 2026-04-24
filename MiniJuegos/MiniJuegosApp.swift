import SwiftUI

@main
struct MiniJuegosApp: App {
    @StateObject private var coordinator = GameCoordinator()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(coordinator)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var coordinator: GameCoordinator

    var body: some View {
        switch coordinator.phase {
        case .home:
            HomeView()
        case .lobby:
            LobbyView()
        case .picking:
            GamePickerView()
        case .playing:
            GameContainerView()
        }
    }
}
