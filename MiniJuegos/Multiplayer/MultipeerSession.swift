import Foundation
import MultipeerConnectivity

/// Service type para Bonjour/MultipeerConnectivity.
/// Declarado en Info.plist como `_mjg-room._tcp` / `_mjg-room._udp`.
let mjgServiceType = "mjg-room"

/// Cliente + anfitrión al mismo tiempo: anunciamos y buscamos.
/// El código de sala de 4 chars va en `discoveryInfo["code"]` y el browser
/// sólo acepta peers cuyo código coincide.
final class MultipeerSession: NSObject, ObservableObject {

    /// Evento recibido de un peer (decodificado de JSON).
    var onMessage: ((PeerMessage, MCPeerID) -> Void)?
    /// El estado de conexión cambió.
    var onStateChange: ((MCSessionState, MCPeerID) -> Void)?

    @Published private(set) var connectedPeers: [MCPeerID] = []
    @Published private(set) var mode: Mode = .idle
    @Published private(set) var roomCode: String?

    enum Mode: Equatable {
        case idle
        case host        // creó sala, se anuncia
        case client      // busca sala con código
    }

    private let myPeerID: MCPeerID
    private(set) var session: MCSession

    private var advertiser: MCNearbyServiceAdvertiser?
    private var browser: MCNearbyServiceBrowser?

    /// Código de sala que estamos buscando como cliente.
    private var joiningCode: String?

    init(displayName: String) {
        let cleanName = displayName.isEmpty ? "Jugador" : String(displayName.prefix(20))
        self.myPeerID = MCPeerID(displayName: cleanName)
        self.session = MCSession(peer: myPeerID,
                                 securityIdentity: nil,
                                 encryptionPreference: .required)
        super.init()
        self.session.delegate = self
    }

    // MARK: Host

    /// Crea sala, devuelve código. Cualquier cliente cercano con ese código conecta.
    func startHosting() -> String {
        stopEverything()
        let code = RoomCode.random()
        self.roomCode = code
        self.mode = .host
        let info = ["code": code]
        let ad = MCNearbyServiceAdvertiser(peer: myPeerID,
                                           discoveryInfo: info,
                                           serviceType: mjgServiceType)
        ad.delegate = self
        ad.startAdvertisingPeer()
        self.advertiser = ad
        return code
    }

    // MARK: Client

    /// Busca sala con ese código. Cuando aparece, invita automáticamente.
    func join(code: String) {
        stopEverything()
        let normalized = RoomCode.normalize(code)
        guard RoomCode.isValid(normalized) else { return }
        self.roomCode = normalized
        self.joiningCode = normalized
        self.mode = .client
        let b = MCNearbyServiceBrowser(peer: myPeerID, serviceType: mjgServiceType)
        b.delegate = self
        b.startBrowsingForPeers()
        self.browser = b
    }

    // MARK: Send

    func send(_ message: PeerMessage) {
        guard !session.connectedPeers.isEmpty else { return }
        do {
            let data = try JSONEncoder().encode(message)
            try session.send(data, toPeers: session.connectedPeers, with: .reliable)
        } catch {
            // En prod loguearíamos. Silencioso para no romper el juego.
        }
    }

    // MARK: Shutdown

    func stopEverything() {
        advertiser?.stopAdvertisingPeer()
        advertiser?.delegate = nil
        advertiser = nil
        browser?.stopBrowsingForPeers()
        browser?.delegate = nil
        browser = nil
        session.disconnect()
        DispatchQueue.main.async {
            self.connectedPeers = []
            self.mode = .idle
            self.roomCode = nil
            self.joiningCode = nil
        }
        // Re-crear sesión para futuros reintentos
        let s = MCSession(peer: myPeerID,
                         securityIdentity: nil,
                         encryptionPreference: .required)
        s.delegate = self
        self.session = s
    }

    var myDisplayName: String { myPeerID.displayName }
    var myPeer: MCPeerID { myPeerID }
}

extension MultipeerSession: MCSessionDelegate {
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            self.connectedPeers = session.connectedPeers
            self.onStateChange?(state, peerID)
            // Cuando conectamos, dejamos de anunciar/buscar: sólo 1v1.
            if state == .connected {
                self.advertiser?.stopAdvertisingPeer()
                self.browser?.stopBrowsingForPeers()
            }
        }
    }

    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        guard let msg = try? JSONDecoder().decode(PeerMessage.self, from: data) else { return }
        DispatchQueue.main.async {
            self.onMessage?(msg, peerID)
        }
    }

    // Sin uso: no transferimos streams/archivos.
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {}
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {}
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {}
}

extension MultipeerSession: MCNearbyServiceAdvertiserDelegate {
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser,
                    didReceiveInvitationFromPeer peerID: MCPeerID,
                    withContext context: Data?,
                    invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        // Aceptamos siempre mientras seamos host y no estemos conectados.
        let accept = (mode == .host) && session.connectedPeers.isEmpty
        invitationHandler(accept, accept ? session : nil)
    }
}

extension MultipeerSession: MCNearbyServiceBrowserDelegate {
    func browser(_ browser: MCNearbyServiceBrowser,
                 foundPeer peerID: MCPeerID,
                 withDiscoveryInfo info: [String: String]?) {
        // Filtramos por código: sólo invitamos si coincide.
        guard mode == .client,
              let wanted = joiningCode,
              let theirCode = info?["code"],
              theirCode == wanted,
              session.connectedPeers.isEmpty
        else { return }
        browser.invitePeer(peerID, to: session, withContext: nil, timeout: 10)
    }

    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        // Nada: si el peer se cayó antes de conectar, seguimos buscando.
    }
}
