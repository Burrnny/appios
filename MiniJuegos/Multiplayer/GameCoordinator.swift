import Foundation
import Combine
import UIKit
import MultipeerConnectivity

/// Coordina el flujo global de la app:
/// - qué pantalla se muestra,
/// - multiplayer (sesión),
/// - estado del match (scores, juego activo, seed),
/// - handshake de reinicio mutuo.
@MainActor
final class GameCoordinator: ObservableObject {

    enum Phase {
        case home      // pantalla inicial: nombre + crear/unirse
        case lobby     // conectados, esperando elegir juego
        case picking   // eligiendo juego
        case playing   // juego en curso
    }

    // UI
    @Published var phase: Phase = .home
    @Published var playerName: String = defaultPlayerName()
    @Published var joinCodeInput: String = ""

    // Match state
    @Published var currentGame: GameType?
    @Published var currentSeed: UInt64?
    @Published var myScore: Int = 0
    @Published var theirScore: Int = 0
    @Published var winnerUUID: String?

    // Handshake de reinicio
    @Published var iRequestedRestart: Bool = false
    @Published var theyRequestedRestart: Bool = false

    // Multiplayer
    @Published private(set) var session: MultipeerSession?
    @Published private(set) var peerName: String = ""
    @Published private(set) var peerUUID: String = ""

    /// UUID propio (persistente en memoria; no sobrevive reinstalación, no hace falta).
    let myUUID: String = UUID().uuidString

    // MARK: Start/Stop

    func startHosting() {
        let s = ensureSession()
        _ = s.startHosting()
    }

    func joinWithCode(_ code: String) {
        let s = ensureSession()
        s.join(code: code)
    }

    @discardableResult
    private func ensureSession() -> MultipeerSession {
        if let s = session { return s }
        let s = MultipeerSession(displayName: playerName)
        s.onMessage = { [weak self] msg, peer in
            Task { @MainActor in self?.handle(msg, from: peer) }
        }
        s.onStateChange = { [weak self] state, peer in
            Task { @MainActor in self?.handleStateChange(state, peer: peer) }
        }
        self.session = s
        return s
    }

    func leaveRoom() {
        send(.leave)
        session?.stopEverything()
        resetMatchState()
        phase = .home
    }

    private func resetMatchState() {
        currentGame = nil
        currentSeed = nil
        myScore = 0
        theirScore = 0
        winnerUUID = nil
        iRequestedRestart = false
        theyRequestedRestart = false
        peerName = ""
        peerUUID = ""
    }

    // MARK: Recibir

    private func handleStateChange(_ state: MCSessionState, peer: MCPeerID) {
        switch state {
        case .connected:
            // Mandamos hello para que ambos sepan el UUID del otro.
            send(.hello(name: playerName, uuid: myUUID))
            if phase == .home { phase = .lobby }
        case .notConnected:
            // Si nos quedamos sin peer y estábamos jugando/lobby, volvemos a home.
            if (session?.connectedPeers.isEmpty ?? true) && phase != .home {
                resetMatchState()
                phase = .home
            }
        case .connecting:
            break
        @unknown default:
            break
        }
    }

    private func handle(_ msg: PeerMessage, from peer: MCPeerID) {
        switch msg {
        case .hello(let name, let uuid):
            self.peerName = name
            self.peerUUID = uuid
            if phase == .home { phase = .lobby }

        case .chooseGame:
            // Reservado por si querés que el flujo sea "propongo → el otro confirma".
            // Hoy el host empieza directo con startGame.
            break

        case .startGame(let seed, let g):
            beginGame(g, seed: seed)

        case .gameEvent:
            // Reservado para futuros eventos intra-juego. Los juegos leen directo del coordinator.
            break

        case .scoreUpdate(let s):
            self.theirScore = s

        case .finishGame(let winner):
            self.winnerUUID = winner

        case .requestRestart:
            theyRequestedRestart = true
            maybeCompleteRestart()

        case .cancelRestart:
            theyRequestedRestart = false

        case .agreeRestart:
            // Redundante con requestRestart en un 1v1; lo tratamos igual.
            theyRequestedRestart = true
            maybeCompleteRestart()

        case .leave:
            session?.stopEverything()
            resetMatchState()
            phase = .home
        }
    }

    // MARK: Mandar

    func send(_ msg: PeerMessage) {
        session?.send(msg)
    }

    func proposeGame(_ g: GameType) {
        // El que propone también genera la seed inicial para asegurar determinismo.
        let seed = SeedFactory.random()
        send(.startGame(seed: seed, game: g))
        beginGame(g, seed: seed)
    }

    private func beginGame(_ g: GameType, seed: UInt64) {
        currentGame = g
        currentSeed = seed
        myScore = 0
        theirScore = 0
        winnerUUID = nil
        iRequestedRestart = false
        theyRequestedRestart = false
        phase = .playing
    }

    // MARK: Scoring

    func setMyScore(_ s: Int) {
        myScore = s
        send(.scoreUpdate(score: s))
    }

    func declareWinner(_ uuid: String) {
        winnerUUID = uuid
        send(.finishGame(winnerUUID: uuid))
    }

    // MARK: Reinicio mutuo

    func requestRestart() {
        iRequestedRestart = true
        send(.requestRestart)
        maybeCompleteRestart()
    }

    func cancelRestart() {
        iRequestedRestart = false
        send(.cancelRestart)
    }

    /// Cuando ambos aceptaron, el peer con UUID más bajo genera seed y la manda.
    private func maybeCompleteRestart() {
        guard iRequestedRestart && theyRequestedRestart else { return }
        guard let game = currentGame else { return }
        if seedOwnerForRestart() == myUUID {
            let newSeed = SeedFactory.random()
            send(.startGame(seed: newSeed, game: game))
            beginGame(game, seed: newSeed)
        }
        // Si el owner es el otro, esperamos su startGame.
    }

    /// UUID del peer que "manda" en el próximo reinicio: el menor lexicográficamente.
    private func seedOwnerForRestart() -> String {
        peerUUID.isEmpty ? myUUID : min(myUUID, peerUUID)
    }

    func backToPicker() {
        currentGame = nil
        currentSeed = nil
        myScore = 0
        theirScore = 0
        winnerUUID = nil
        iRequestedRestart = false
        theyRequestedRestart = false
        phase = .picking
    }

    func goToPicker() {
        phase = .picking
    }

    // MARK: Helpers

    private static func defaultPlayerName() -> String {
        let raw = UIDevice.current.name.trimmingCharacters(in: .whitespacesAndNewlines)
        return raw.isEmpty ? "Jugador" : String(raw.prefix(20))
    }
}
