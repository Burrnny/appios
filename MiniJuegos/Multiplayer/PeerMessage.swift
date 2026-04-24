import Foundation

/// Mensajes intercambiados entre peers. Codable → JSON.
enum PeerMessage: Codable {
    case hello(name: String, uuid: String)
    case chooseGame(GameType)
    case startGame(seed: UInt64, game: GameType)
    case gameEvent(Data)
    case scoreUpdate(score: Int)
    case finishGame(winnerUUID: String)
    case requestRestart
    case cancelRestart
    case agreeRestart
    case leave

    private enum Kind: String, Codable {
        case hello, chooseGame, startGame, gameEvent
        case scoreUpdate, finishGame
        case requestRestart, cancelRestart, agreeRestart
        case leave
    }

    private enum CodingKeys: String, CodingKey {
        case kind, name, uuid, game, seed, data, score, winnerUUID
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .hello(let name, let uuid):
            try c.encode(Kind.hello, forKey: .kind)
            try c.encode(name, forKey: .name)
            try c.encode(uuid, forKey: .uuid)
        case .chooseGame(let g):
            try c.encode(Kind.chooseGame, forKey: .kind)
            try c.encode(g, forKey: .game)
        case .startGame(let seed, let g):
            try c.encode(Kind.startGame, forKey: .kind)
            try c.encode(seed, forKey: .seed)
            try c.encode(g, forKey: .game)
        case .gameEvent(let data):
            try c.encode(Kind.gameEvent, forKey: .kind)
            try c.encode(data, forKey: .data)
        case .scoreUpdate(let score):
            try c.encode(Kind.scoreUpdate, forKey: .kind)
            try c.encode(score, forKey: .score)
        case .finishGame(let winner):
            try c.encode(Kind.finishGame, forKey: .kind)
            try c.encode(winner, forKey: .winnerUUID)
        case .requestRestart:
            try c.encode(Kind.requestRestart, forKey: .kind)
        case .cancelRestart:
            try c.encode(Kind.cancelRestart, forKey: .kind)
        case .agreeRestart:
            try c.encode(Kind.agreeRestart, forKey: .kind)
        case .leave:
            try c.encode(Kind.leave, forKey: .kind)
        }
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try c.decode(Kind.self, forKey: .kind)
        switch kind {
        case .hello:
            let name = try c.decode(String.self, forKey: .name)
            let uuid = try c.decode(String.self, forKey: .uuid)
            self = .hello(name: name, uuid: uuid)
        case .chooseGame:
            self = .chooseGame(try c.decode(GameType.self, forKey: .game))
        case .startGame:
            let seed = try c.decode(UInt64.self, forKey: .seed)
            let g = try c.decode(GameType.self, forKey: .game)
            self = .startGame(seed: seed, game: g)
        case .gameEvent:
            self = .gameEvent(try c.decode(Data.self, forKey: .data))
        case .scoreUpdate:
            self = .scoreUpdate(score: try c.decode(Int.self, forKey: .score))
        case .finishGame:
            self = .finishGame(winnerUUID: try c.decode(String.self, forKey: .winnerUUID))
        case .requestRestart:
            self = .requestRestart
        case .cancelRestart:
            self = .cancelRestart
        case .agreeRestart:
            self = .agreeRestart
        case .leave:
            self = .leave
        }
    }
}
