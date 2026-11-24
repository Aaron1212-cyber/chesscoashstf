import Foundation

enum MoveClass: String, Codable, CaseIterable {
    case brilliant, great, best, excellent, good, book, inaccuracy, mistake, miss, blunder
}

/// Engine score from the side-to-move's point of view (UCI convention).
struct Score: Codable, Hashable { var cp: Int?; var mate: Int? }

struct EngineLine: Codable, Hashable {
    var uci: String          // first move of the PV
    var pv: [String]
    var score: Score
    var depth: Int
}

/// Result of analysing one position. `lines` sorted by MultiPV rank (best first).
struct PositionEval: Codable, Hashable {
    var fen: String
    var lines: [EngineLine]
    var isCheckmate = false  // side to move is mated

    /// Display text from White's point of view, e.g. "+1.4", "-0.3", "M3".
    func whiteText(whiteToMove: Bool) -> String {
        if isCheckmate { return whiteToMove ? "0-1" : "1-0" }
        guard let s = lines.first?.score else { return "0.0" }
        let sign = whiteToMove ? 1 : -1
        if let m = s.mate { let v = m * sign; return v > 0 ? "M\(v)" : "-M\(-v)" }
        return String(format: "%+.1f", Double((s.cp ?? 0) * sign) / 100)
    }
}

/// Info about one played move, produced by the rules layer.
struct PlyInfo: Codable {
    let uci: String
    let san: String
    let isBook: Bool
    let sacrifice: Bool
}

struct ReviewedMove: Codable, Identifiable {
    var id: Int { ply }
    let ply: Int            // 0-based; even = White
    let san: String
    let uci: String
    let moveClass: MoveClass
    let winLoss: Double
    let bestUCI: String?
    let evalAfterWhiteWP: Double
}

struct GameReview: Codable {
    var moves: [ReviewedMove]
    var winPercentWhite: [Double]   // one per position (N+1)
    var accuracyWhite: Double
    var accuracyBlack: Double
    func counts(white: Bool) -> [MoveClass: Int] {
        var d: [MoveClass: Int] = [:]
        for m in moves where (m.ply % 2 == 0) == white { d[m.moveClass, default: 0] += 1 }
        return d
    }
}
