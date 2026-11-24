import Foundation

struct StoredAnalysis: Codable {
    var depth: Int
    var evals: [PositionEval?]
    var plies: [PlyInfo]?
}

/// JSON files in Application Support. Partial analyses are saved so work resumes after backgrounding.
actor AnalysisStore {
    static let shared = AnalysisStore()

    private func url(_ id: String, _ depth: Int) -> URL {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Reviews", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let safe = id.components(separatedBy: "/").suffix(2).joined(separator: "_")
            .filter { $0.isLetter || $0.isNumber || $0 == "_" }
        return dir.appendingPathComponent("\(safe)_d\(depth).json")
    }

    func load(id: String, depth: Int) -> StoredAnalysis? {
        guard let data = try? Data(contentsOf: url(id, depth)) else { return nil }
        return try? JSONDecoder().decode(StoredAnalysis.self, from: data)
    }

    func save(_ a: StoredAnalysis, id: String) {
        if let data = try? JSONEncoder().encode(a) { try? data.write(to: url(id, a.depth), options: .atomic) }
    }
}
