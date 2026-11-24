import Foundation

struct ParsedGame {
    var headers: [String: String]
    var moves: [Move]
    var sans: [String]
    var positions: [Position]    // count = moves.count + 1
}

enum PGNParser {
    /// Movetext without comments/variations/NAGs/move numbers/results.
    static func sanTokens(_ text: String) -> [String] {
        var cleaned = ""
        var brace = false, paren = 0
        var lineComment = false
        for ch in text {
            if lineComment { if ch == "\n" { lineComment = false }; continue }
            if brace { if ch == "}" { brace = false }; continue }
            if ch == "{" { brace = true; continue }
            if ch == ";" { lineComment = true; continue }
            if ch == "(" { paren += 1; continue }
            if ch == ")" { paren = max(0, paren - 1); continue }
            if paren > 0 { continue }
            cleaned.append(ch)
        }
        var out: [String] = []
        for raw in cleaned.split(whereSeparator: { $0 == " " || $0 == "\n" || $0 == "\t" || $0 == "\r" }) {
            var t = String(raw)
            if t.hasPrefix("$") { continue }
            if let idx = t.lastIndex(of: ".") { t = String(t[t.index(after: idx)...]) }
            if t.isEmpty || ["1-0", "0-1", "1/2-1/2", "*"].contains(t) { continue }
            out.append(t)
        }
        return out
    }

    static func parse(_ pgn: String) -> ParsedGame? {
        var headers: [String: String] = [:]
        var body = ""
        for line in pgn.split(separator: "\n", omittingEmptySubsequences: false) {
            let l = line.trimmingCharacters(in: .whitespaces)
            if l.hasPrefix("["), l.hasSuffix("]") {
                let inner = l.dropFirst().dropLast()
                if let sp = inner.firstIndex(of: " ") {
                    let key = String(inner[inner.startIndex..<sp])
                    let val = inner[inner.index(after: sp)...].trimmingCharacters(in: CharacterSet(charactersIn: "\" "))
                    headers[key] = val
                }
            } else {
                body += l + "\n"
            }
        }
        if let v = headers["Variant"], v.lowercased() != "chess" { return nil }
        var pos: Position
        if headers["SetUp"] == "1", let f = headers["FEN"], let p = Position(fen: f) { pos = p }
        else if headers["FEN"] != nil { return nil }
        else { pos = .start }

        var moves: [Move] = [], sans: [String] = [], positions = [pos]
        for tok in sanTokens(body) {
            guard let m = pos.move(fromSAN: tok) else { break }
            sans.append(pos.san(m))
            moves.append(m)
            pos = pos.applying(m)
            positions.append(pos)
        }
        return ParsedGame(headers: headers, moves: moves, sans: sans, positions: positions)
    }
}
