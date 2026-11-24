import Foundation

enum PColor: Int, Codable {
    case white, black
    var opp: PColor { self == .white ? .black : .white }
}

enum PType: Int {
    case pawn, knight, bishop, rook, queen, king
    var letter: String { ["", "N", "B", "R", "Q", "K"][rawValue] }
    var value: Int { [1, 3, 3, 5, 9, 0][rawValue] }
}

struct Piece: Equatable {
    var type: PType
    var color: PColor

    init(type: PType, color: PColor) { self.type = type; self.color = color }

    init?(fen c: Character) {
        let map: [Character: PType] = ["p": .pawn, "n": .knight, "b": .bishop, "r": .rook, "q": .queen, "k": .king]
        guard let t = map[Character(c.lowercased())] else { return nil }
        self.init(type: t, color: c.isUppercase ? .white : .black)
    }

    var fenChar: Character {
        let c = ["p", "n", "b", "r", "q", "k"][type.rawValue]
        return Character(color == .white ? c.uppercased() : c)
    }
    var glyph: String { ["♟", "♞", "♝", "♜", "♛", "♚"][type.rawValue] + "\u{FE0E}" }
}

func sqName(_ i: Int) -> String {
    String(UnicodeScalar(UInt8(97 + i % 8))) + String(i / 8 + 1)
}
func sqIndex(_ s: String) -> Int? {
    let u = Array(s.utf8)
    guard u.count == 2, u[0] >= 97, u[0] <= 104, u[1] >= 49, u[1] <= 56 else { return nil }
    return Int(u[1] - 49) * 8 + Int(u[0] - 97)
}

struct Move: Equatable, Hashable {
    var from: Int
    var to: Int
    var promo: PType? = nil
    var uci: String {
        sqName(from) + sqName(to) + (promo.map { $0.letter.lowercased() } ?? "")
    }
}

struct CastleRights: OptionSet {
    let rawValue: Int
    static let whiteKing = CastleRights(rawValue: 1)
    static let whiteQueen = CastleRights(rawValue: 2)
    static let blackKing = CastleRights(rawValue: 4)
    static let blackQueen = CastleRights(rawValue: 8)
}

struct Position {
    var board: [Piece?] = Array(repeating: nil, count: 64)   // index = rank * 8 + file, a1 = 0
    var turn: PColor = .white
    var castling: CastleRights = []
    var ep: Int? = nil
    var halfmove = 0
    var fullmove = 1

    static let startFEN = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1"
    static var start: Position { Position(fen: startFEN)! }

    private static let knightD = [(1, 2), (2, 1), (2, -1), (1, -2), (-1, -2), (-2, -1), (-2, 1), (-1, 2)]
    private static let kingD = [(1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1), (0, -1), (1, -1)]
    private static let bishopD = [(1, 1), (-1, 1), (-1, -1), (1, -1)]
    private static let rookD = [(1, 0), (-1, 0), (0, 1), (0, -1)]

    // MARK: FEN

    init() {}

    init?(fen: String) {
        let parts = fen.split(separator: " ").map(String.init)
        guard parts.count >= 4 else { return nil }
        var rank = 7, file = 0
        for ch in parts[0] {
            if ch == "/" { rank -= 1; file = 0 }
            else if let d = ch.wholeNumberValue { file += d }
            else if let p = Piece(fen: ch), rank >= 0, file < 8 { board[rank * 8 + file] = p; file += 1 }
            else { return nil }
        }
        turn = parts[1] == "b" ? .black : .white
        for c in parts[2] {
            switch c {
            case "K": castling.insert(.whiteKing)
            case "Q": castling.insert(.whiteQueen)
            case "k": castling.insert(.blackKing)
            case "q": castling.insert(.blackQueen)
            default: break
            }
        }
        ep = parts[3] == "-" ? nil : sqIndex(parts[3])
        if parts.count > 4 { halfmove = Int(parts[4]) ?? 0 }
        if parts.count > 5 { fullmove = Int(parts[5]) ?? 1 }
    }

    var fen: String {
        var s = ""
        for r in stride(from: 7, through: 0, by: -1) {
            var empty = 0
            for f in 0..<8 {
                if let p = board[r * 8 + f] {
                    if empty > 0 { s += "\(empty)"; empty = 0 }
                    s.append(p.fenChar)
                } else { empty += 1 }
            }
            if empty > 0 { s += "\(empty)" }
            if r > 0 { s += "/" }
        }
        var c = ""
        if castling.contains(.whiteKing) { c += "K" }
        if castling.contains(.whiteQueen) { c += "Q" }
        if castling.contains(.blackKing) { c += "k" }
        if castling.contains(.blackQueen) { c += "q" }
        if c.isEmpty { c = "-" }
        return "\(s) \(turn == .white ? "w" : "b") \(c) \(ep.map(sqName) ?? "-") \(halfmove) \(fullmove)"
    }

    /// Board + side to move + castling (no en passant, no clocks). Used for opening-book lookup.
    var key: String { fen.split(separator: " ").prefix(3).joined(separator: " ") }

    // MARK: Attacks

    func kingSquare(_ c: PColor) -> Int? {
        board.firstIndex { $0 == Piece(type: .king, color: c) }
    }

    func isAttacked(_ sq: Int, by c: PColor) -> Bool {
        let f = sq % 8, r = sq / 8
        let pr = r + (c == .white ? -1 : 1)
        if pr >= 0 && pr < 8 {
            for df in [-1, 1] {
                let pf = f + df
                if pf >= 0 && pf < 8, board[pr * 8 + pf] == Piece(type: .pawn, color: c) { return true }
            }
        }
        for (df, dr) in Position.knightD {
            let nf = f + df, nr = r + dr
            if nf >= 0 && nf < 8 && nr >= 0 && nr < 8, board[nr * 8 + nf] == Piece(type: .knight, color: c) { return true }
        }
        for (df, dr) in Position.kingD {
            let nf = f + df, nr = r + dr
            if nf >= 0 && nf < 8 && nr >= 0 && nr < 8, board[nr * 8 + nf] == Piece(type: .king, color: c) { return true }
        }
        for (dirs, t) in [(Position.bishopD, PType.bishop), (Position.rookD, PType.rook)] {
            for (df, dr) in dirs {
                var nf = f + df, nr = r + dr
                while nf >= 0 && nf < 8 && nr >= 0 && nr < 8 {
                    if let p = board[nr * 8 + nf] {
                        if p.color == c && (p.type == t || p.type == .queen) { return true }
                        break
                    }
                    nf += df; nr += dr
                }
            }
        }
        return false
    }

    var inCheck: Bool {
        guard let k = kingSquare(turn) else { return false }
        return isAttacked(k, by: turn.opp)
    }

    // MARK: Move generation

    private func addPawn(_ from: Int, _ to: Int, _ promo: Bool, _ out: inout [Move]) {
        if promo { for t in [PType.queen, .rook, .bishop, .knight] { out.append(Move(from: from, to: to, promo: t)) } }
        else { out.append(Move(from: from, to: to)) }
    }

    func pseudoMoves() -> [Move] {
        var out: [Move] = []
        for sq in 0..<64 {
            guard let p = board[sq], p.color == turn else { continue }
            let f = sq % 8, r = sq / 8
            switch p.type {
            case .pawn:
                let dir = turn == .white ? 1 : -1
                let startR = turn == .white ? 1 : 6
                let lastR = turn == .white ? 7 : 0
                let nr = r + dir
                guard nr >= 0 && nr < 8 else { break }
                if board[nr * 8 + f] == nil {
                    addPawn(sq, nr * 8 + f, nr == lastR, &out)
                    if r == startR && board[(r + 2 * dir) * 8 + f] == nil {
                        out.append(Move(from: sq, to: (r + 2 * dir) * 8 + f))
                    }
                }
                for df in [-1, 1] {
                    let nf = f + df
                    guard nf >= 0 && nf < 8 else { continue }
                    let t = nr * 8 + nf
                    if let q = board[t] { if q.color != turn { addPawn(sq, t, nr == lastR, &out) } }
                    else if t == ep { out.append(Move(from: sq, to: t)) }
                }
            case .knight, .king:
                for (df, dr) in (p.type == .knight ? Position.knightD : Position.kingD) {
                    let nf = f + df, nr = r + dr
                    guard nf >= 0 && nf < 8 && nr >= 0 && nr < 8 else { continue }
                    let t = nr * 8 + nf
                    if board[t]?.color != turn { out.append(Move(from: sq, to: t)) }
                }
                if p.type == .king { addCastling(sq, &out) }
            case .bishop, .rook, .queen:
                var dirs: [(Int, Int)] = []
                if p.type != .rook { dirs += Position.bishopD }
                if p.type != .bishop { dirs += Position.rookD }
                for (df, dr) in dirs {
                    var nf = f + df, nr = r + dr
                    while nf >= 0 && nf < 8 && nr >= 0 && nr < 8 {
                        let t = nr * 8 + nf
                        if let q = board[t] {
                            if q.color != turn { out.append(Move(from: sq, to: t)) }
                            break
                        }
                        out.append(Move(from: sq, to: t))
                        nf += df; nr += dr
                    }
                }
            }
        }
        return out
    }

    private func addCastling(_ sq: Int, _ out: inout [Move]) {
        let base = turn == .white ? 0 : 56
        guard sq == base + 4 else { return }
        let ks: CastleRights = turn == .white ? .whiteKing : .blackKing
        let qs: CastleRights = turn == .white ? .whiteQueen : .blackQueen
        let rook = Piece(type: .rook, color: turn)
        let opp = turn.opp
        if castling.contains(ks), board[base + 5] == nil, board[base + 6] == nil, board[base + 7] == rook,
           !isAttacked(base + 4, by: opp), !isAttacked(base + 5, by: opp), !isAttacked(base + 6, by: opp) {
            out.append(Move(from: sq, to: base + 6))
        }
        if castling.contains(qs), board[base + 3] == nil, board[base + 2] == nil, board[base + 1] == nil, board[base] == rook,
           !isAttacked(base + 4, by: opp), !isAttacked(base + 3, by: opp), !isAttacked(base + 2, by: opp) {
            out.append(Move(from: sq, to: base + 2))
        }
    }

    func legalMoves() -> [Move] {
        pseudoMoves().filter { m in
            let n = applying(m)
            guard let k = n.kingSquare(turn) else { return false }
            return !n.isAttacked(k, by: turn.opp)
        }
    }

    func applying(_ m: Move) -> Position {
        var p = self
        guard let piece = board[m.from] else { return p }
        let captured = board[m.to]
        p.board[m.from] = nil
        p.halfmove = (piece.type == .pawn || captured != nil) ? 0 : halfmove + 1
        if piece.type == .pawn, m.to == ep, captured == nil, m.from % 8 != m.to % 8 {
            p.board[m.to + (turn == .white ? -8 : 8)] = nil
        }
        if piece.type == .king, abs(m.to - m.from) == 2 {
            if m.to > m.from { p.board[m.from + 3] = nil; p.board[m.from + 1] = Piece(type: .rook, color: turn) }
            else { p.board[m.from - 4] = nil; p.board[m.from - 1] = Piece(type: .rook, color: turn) }
        }
        p.board[m.to] = m.promo.map { Piece(type: $0, color: turn) } ?? piece
        p.ep = (piece.type == .pawn && abs(m.to - m.from) == 16) ? (m.from + m.to) / 2 : nil
        if piece.type == .king {
            p.castling.subtract(turn == .white ? [.whiteKing, .whiteQueen] : [.blackKing, .blackQueen])
        }
        for s in [m.from, m.to] {
            switch s {
            case 0: p.castling.remove(.whiteQueen)
            case 7: p.castling.remove(.whiteKing)
            case 56: p.castling.remove(.blackQueen)
            case 63: p.castling.remove(.blackKing)
            default: break
            }
        }
        if turn == .black { p.fullmove += 1 }
        p.turn = turn.opp
        return p
    }

    // MARK: SAN / UCI

    private func fileLetter(_ sq: Int) -> String { String(UnicodeScalar(UInt8(97 + sq % 8))) }

    func san(_ m: Move, legal: [Move]? = nil, suffix: Bool = true) -> String {
        guard let piece = board[m.from] else { return "" }
        var s = ""
        if piece.type == .king, abs(m.to - m.from) == 2 {
            s = m.to > m.from ? "O-O" : "O-O-O"
        } else {
            let isCapture = board[m.to] != nil || (piece.type == .pawn && m.from % 8 != m.to % 8)
            if piece.type == .pawn {
                if isCapture { s += fileLetter(m.from) + "x" }
                s += sqName(m.to)
                if let pr = m.promo { s += "=" + pr.letter }
            } else {
                s += piece.type.letter
                let others = (legal ?? legalMoves()).filter {
                    $0.to == m.to && $0.from != m.from && board[$0.from]?.type == piece.type
                }
                if !others.isEmpty {
                    let sameFile = others.contains { $0.from % 8 == m.from % 8 }
                    let sameRank = others.contains { $0.from / 8 == m.from / 8 }
                    if !sameFile { s += fileLetter(m.from) }
                    else if !sameRank { s += "\(m.from / 8 + 1)" }
                    else { s += sqName(m.from) }
                }
                if isCapture { s += "x" }
                s += sqName(m.to)
            }
        }
        if suffix {
            let n = applying(m)
            if n.inCheck { s += n.legalMoves().isEmpty ? "#" : "+" }
        }
        return s
    }

    func move(fromSAN token: String) -> Move? {
        var t = token.replacingOccurrences(of: "0", with: "O")
        t = t.filter { !"+#!?".contains($0) }
        let legal = legalMoves()
        for m in legal {
            guard t.hasPrefix("O") || t.contains(sqName(m.to)) else { continue }
            if san(m, legal: legal, suffix: false) == t { return m }
        }
        return nil
    }

    func move(fromUCI uci: String) -> Move? {
        legalMoves().first { $0.uci == uci }
    }

    // MARK: Misc

    func material(_ c: PColor) -> Int {
        board.reduce(0) { $0 + (($1?.color == c) ? $1!.type.value : 0) }
    }

    var isCheckmate: Bool { inCheck && legalMoves().isEmpty }

    func perft(_ depth: Int) -> Int {
        if depth == 0 { return 1 }
        let moves = legalMoves()
        if depth == 1 { return moves.count }
        return moves.reduce(0) { $0 + applying($1).perft(depth - 1) }
    }
}
