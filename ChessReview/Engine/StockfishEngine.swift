import Foundation
import ChessKitEngine

enum EngineError: LocalizedError {
    case noStream, streamEnded
    var errorDescription: String? {
        switch self {
        case .noStream: return "Engine failed to start."
        case .streamEnded: return "Engine stopped unexpectedly."
        }
    }
}

/// Wraps ChessKitEngine's bundled Stockfish. Add the two NNUE files to Resources (see README).
actor StockfishEngine: EngineService {
    static let shared = StockfishEngine()

    private let engine = Engine(type: .stockfish)
    private var iterator: AsyncStream<EngineResponse>.Iterator?

    private func ensureStarted() async throws {
        if iterator != nil { return }
        let cores = ProcessInfo.processInfo.activeProcessorCount
        await engine.start(coreCount: cores, multipv: 2)
        guard let stream = await engine.responseStream else { throw EngineError.noStream }
        var it = stream.makeAsyncIterator()
        while let r = await it.next() { if r == .readyok { break } }
        iterator = it
        await engine.send(command: .setoption(id: "Hash", value: "128"))
    }

    func analyze(fen: String, multiPV: Int = 2, depth: Int) async throws -> PositionEval {
        try await ensureStarted()
        guard var it = iterator else { throw EngineError.noStream }
        await engine.send(command: .position(.fen(fen)))
        await engine.send(command: .go(depth: depth))

        var lines: [Int: EngineLine] = [:]
        var cancelled = false
        while let r = await it.next() {
            if Task.isCancelled && !cancelled {
                cancelled = true
                await engine.send(command: .stop)
            }
            switch r {
            case .info(let info):
                guard let pv = info.pv, let first = pv.first, let sc = info.score,
                      sc.lowerbound != true, sc.upperbound != true, let d = info.depth else { continue }
                let score = sc.mate != nil
                    ? Score(cp: nil, mate: sc.mate)
                    : Score(cp: Int((sc.cp ?? 0).rounded()), mate: nil)
                lines[info.multipv ?? 1] = EngineLine(uci: first, pv: pv, score: score, depth: d)
            case .bestmove:
                if cancelled { throw CancellationError() }
                let sorted = lines.sorted { $0.key < $1.key }.map { $0.value }
                return PositionEval(fen: fen, lines: Array(sorted.prefix(multiPV)))
            default:
                break
            }
        }
        throw EngineError.streamEnded
    }
}
