import Foundation

struct ChessComPlayer: Codable { let username: String; let rating: Int; let result: String }
struct ChessComAccuracies: Codable { let white: Double; let black: Double }

struct ChessComGame: Codable, Identifiable, Hashable {
    static func == (a: ChessComGame, b: ChessComGame) -> Bool { a.url == b.url }
    func hash(into h: inout Hasher) { h.combine(url) }

    var id: String { url }
    let url: String
    let pgn: String?
    let timeControl: String
    let timeClass: String
    let endTime: Int
    let rated: Bool
    let rules: String?
    let white: ChessComPlayer
    let black: ChessComPlayer
    let accuracies: ChessComAccuracies?   // only if reviewed on Chess.com -> calibration data

    func isWhite(_ username: String) -> Bool { white.username.lowercased() == username.lowercased() }
    func me(_ username: String) -> ChessComPlayer { isWhite(username) ? white : black }
    func opponent(_ username: String) -> ChessComPlayer { isWhite(username) ? black : white }
    var date: Date { Date(timeIntervalSince1970: TimeInterval(endTime)) }

    enum Outcome { case win, draw, loss }
    func outcome(_ username: String) -> Outcome {
        let r = me(username).result
        if r == "win" { return .win }
        if ["agreed", "repetition", "stalemate", "insufficient", "50move", "timevsinsufficient"].contains(r) { return .draw }
        return .loss
    }
}

protocol GameProvider {
    func validate(username: String) async throws
    func archives(username: String) async throws -> [URL]
    func games(in archive: URL) async throws -> [ChessComGame]
}

actor ChessComClient: GameProvider {
    static let shared = ChessComClient()

    enum APIError: LocalizedError {
        case notFound, http(Int)
        var errorDescription: String? {
            switch self {
            case .notFound: return "Player not found."
            case .http(let c): return "Chess.com returned HTTP \(c)."
            }
        }
    }

    private let decoder: JSONDecoder = {
        let d = JSONDecoder(); d.keyDecodingStrategy = .convertFromSnakeCase; return d
    }()

    private func get<T: Decodable>(_ url: URL, as: T.Type) async throws -> T {
        var req = URLRequest(url: url)
        req.setValue("ChessReviewApp/0.1 (personal project)", forHTTPHeaderField: "User-Agent")
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if code == 404 { throw APIError.notFound }
        guard code == 200 else { throw APIError.http(code) }
        return try decoder.decode(T.self, from: data)
    }

    func validate(username: String) async throws {
        struct P: Decodable { let username: String }
        _ = try await get(URL(string: "https://api.chess.com/pub/player/\(username.lowercased())")!, as: P.self)
    }

    func archives(username: String) async throws -> [URL] {
        struct A: Decodable { let archives: [URL] }
        return try await get(URL(string: "https://api.chess.com/pub/player/\(username.lowercased())/games/archives")!,
                             as: A.self).archives
    }

    func games(in archive: URL) async throws -> [ChessComGame] {
        struct G: Decodable { let games: [ChessComGame] }
        return try await get(archive, as: G.self).games
    }
}
