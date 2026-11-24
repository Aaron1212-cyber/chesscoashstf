import SwiftUI

@MainActor
final class ReviewModel: ObservableObject {
    enum Phase: Equatable { case idle, analyzing(Double), done, failed(String) }

    @Published var phase: Phase = .idle
    @Published var review: GameReview?
    @Published var openingName: String?
    private(set) var parsed: ParsedGame?
    private(set) var evals: [PositionEval] = []
    let game: ChessComGame
    let username: String
    private var task: Task<Void, Never>?

    init(game: ChessComGame, username: String) {
        self.game = game
        self.username = username
    }

    var userIsWhite: Bool { game.isWhite(username) }

    func start(depth: Int) {
        guard task == nil else { return }
        phase = .analyzing(0)
        task = Task { [weak self] in
            await self?.run(depth: depth)
            self?.task = nil
        }
    }

    func cancel() { task?.cancel() }

    private func run(depth: Int) async {
        guard let pgn = game.pgn, game.rules == nil || game.rules == "chess",
              let pg = PGNParser.parse(pgn), !pg.moves.isEmpty else {
            phase = .failed("This game can't be analysed (no PGN, variant, or no moves).")
            return
        }
        parsed = pg
        let n = pg.positions.count
        let fresh = StoredAnalysis(depth: depth, evals: Array(repeating: nil, count: n), plies: nil)
        var stored = await AnalysisStore.shared.load(id: game.id, depth: depth) ?? fresh
        if stored.evals.count != n { stored = fresh }

        UIApplication.shared.isIdleTimerDisabled = true
        defer { UIApplication.shared.isIdleTimerDisabled = false }

        do {
            for i in 0..<n where stored.evals[i] == nil {
                try Task.checkCancellation()
                let pos = pg.positions[i]
                if pos.legalMoves().isEmpty {
                    stored.evals[i] = PositionEval(fen: pos.fen, lines: [], isCheckmate: pos.inCheck)
                } else {
                    stored.evals[i] = try await StockfishEngine.shared.analyze(fen: pos.fen, multiPV: 2, depth: depth)
                }
                phase = .analyzing(Double(i + 1) / Double(n))
                if i % 8 == 7 { await AnalysisStore.shared.save(stored, id: game.id) }
            }
        } catch {
            await AnalysisStore.shared.save(stored, id: game.id)
            phase = error is CancellationError ? .idle : .failed(error.localizedDescription)
            return
        }

        let allEvals = stored.evals.compactMap { $0 }
        if stored.plies == nil {
            let flags = await OpeningBook.shared.bookFlags(pg.positions)
            stored.plies = pg.moves.enumerated().map { i, m in
                PlyInfo(uci: m.uci, san: pg.sans[i], isBook: flags[i + 1],
                        sacrifice: ReviewPipeline.isSacrifice(before: pg.positions[i], after: pg.positions[i + 1],
                                                              afterEval: allEvals[i + 1]))
            }
        }
        await AnalysisStore.shared.save(stored, id: game.id)

        evals = allEvals
        review = ReviewPipeline.review(plies: stored.plies!, evals: allEvals)
        openingName = await OpeningBook.shared.openingName(pg.positions)
        phase = .done
    }
}
