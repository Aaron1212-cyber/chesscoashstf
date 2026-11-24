import Foundation

enum ReviewPipeline {
    /// evals.count must equal plies.count + 1.
    static func review(plies: [PlyInfo], evals: [PositionEval],
                       cfg: ClassifierConfig = .init()) -> GameReview {
        precondition(evals.count == plies.count + 1)

        let wpWhite: [Double] = evals.enumerated().map { i, e in
            let stm = e.isCheckmate ? 0 : (e.lines.first.map { WinPercent.from($0.score) } ?? 50)
            return i % 2 == 0 ? stm : 100 - stm
        }

        var moves: [ReviewedMove] = []
        var losses: [Double] = []
        var prevLoss: Double? = nil
        for (i, ply) in plies.enumerated() {
            let input = PlyInput(ply: ply, before: evals[i], after: evals[i + 1], prevOpponentLoss: prevLoss)
            let (cls, loss) = MoveClassifier.classify(input, cfg: cfg)
            moves.append(ReviewedMove(ply: i, san: ply.san, uci: ply.uci, moveClass: cls, winLoss: loss,
                                      bestUCI: evals[i].lines.first?.uci, evalAfterWhiteWP: wpWhite[i + 1]))
            losses.append(loss); prevLoss = loss
        }
        let acc = Accuracy.game(wpWhite: wpWhite, losses: losses)
        return GameReview(moves: moves, winPercentWhite: wpWhite,
                          accuracyWhite: acc.white, accuracyBlack: acc.black)
    }

    /// Material-based sacrifice test: follow the engine's PV for 4 plies after the move
    /// and check whether the mover is still materially down.
    static func isSacrifice(before: Position, after: Position, afterEval: PositionEval,
                            threshold: Int = 2) -> Bool {
        let me = before.turn
        func balance(_ p: Position) -> Int { p.material(me) - p.material(me.opp) }
        var p = after
        for uci in afterEval.lines.first?.pv.prefix(4) ?? [] {
            guard let m = p.move(fromUCI: uci) else { break }
            p = p.applying(m)
        }
        return balance(p) <= balance(before) - threshold
    }
}
