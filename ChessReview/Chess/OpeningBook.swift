import Foundation

/// Book detection from the lichess chess-openings dataset (openings.tsv in the bundle).
actor OpeningBook {
    static let shared = OpeningBook()
    private var keys = Set<String>()
    private var names: [String: String] = [:]
    private var loaded = false

    private func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        guard let url = Bundle.main.url(forResource: "openings", withExtension: "tsv"),
              let text = try? String(contentsOf: url, encoding: .utf8) else { return }
        for line in text.split(separator: "\n") {
            let cols = line.split(separator: "\t", omittingEmptySubsequences: false)
            guard cols.count >= 3 else { continue }
            var pos = Position.start
            for tok in PGNParser.sanTokens(String(cols[2])) {
                guard let m = pos.move(fromSAN: tok) else { break }
                pos = pos.applying(m)
                keys.insert(pos.key)
            }
            names[pos.key] = String(cols[1])
        }
    }

    /// One flag per position. Book is continuous from the start position.
    func bookFlags(_ positions: [Position]) -> [Bool] {
        loadIfNeeded()
        var inBook = true
        return positions.enumerated().map { i, p in
            if i == 0 { return true }
            if inBook && !keys.contains(p.key) { inBook = false }
            return inBook
        }
    }

    func openingName(_ positions: [Position]) -> String? {
        loadIfNeeded()
        for p in positions.reversed() { if let n = names[p.key] { return n } }
        return nil
    }
}
