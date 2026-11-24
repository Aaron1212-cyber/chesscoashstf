import Foundation

/// Thresholds in win-percentage points. Tune against Chess.com's API `accuracies`.
struct ClassifierConfig {
    var excellent = 2.0
    var good = 5.0
    var inaccuracy = 10.0
    var mistake = 20.0
    var bestEpsilon = 0.5
    var greatGap = 12.0              // best vs 2nd-best line => only move
    var greatMaxWP = 95.0
    var brilliantMaxLoss = 2.0
    var brilliantMinAfterWP = 45.0
    var brilliantMaxBeforeWP = 90.0
    var missMinWinningWP = 70.0
    var missPrevOppLoss = 10.0
}

struct PlyInput {
    let ply: PlyInfo
    let before: PositionEval        // mover to move
    let after: PositionEval         // opponent to move
    let prevOpponentLoss: Double?
}

enum MoveClassifier {
    static func wpBest(_ p: PlyInput) -> Double {
        p.before.lines.first.map { WinPercent.from($0.score) } ?? 50
    }

    static func wpAfter(_ p: PlyInput) -> Double {
        if p.after.isCheckmate { return 100 }
        guard let top = p.after.lines.first else { return 50 } // stalemate
        return 100 - WinPercent.from(top.score)
    }

    static func classify(_ p: PlyInput, cfg: ClassifierConfig = .init()) -> (MoveClass, loss: Double) {
        let best = wpBest(p), after = wpAfter(p)
        let loss = max(0, best - after)
        if p.ply.isBook { return (.book, loss) }

        let isBest = p.ply.uci == p.before.lines.first?.uci || loss <= cfg.bestEpsilon
        let gap = p.before.lines.count > 1 ? best - WinPercent.from(p.before.lines[1].score) : 0

        if loss <= cfg.brilliantMaxLoss, p.ply.sacrifice,
           after >= cfg.brilliantMinAfterWP, best <= cfg.brilliantMaxBeforeWP {
            return (.brilliant, loss)
        }
        if isBest, gap >= cfg.greatGap, best <= cfg.greatMaxWP { return (.great, loss) }
        if isBest { return (.best, loss) }
        if loss <= cfg.excellent { return (.excellent, loss) }
        if loss <= cfg.good { return (.good, loss) }

        if let prev = p.prevOpponentLoss, prev >= cfg.missPrevOppLoss,
           best >= cfg.missMinWinningWP, loss <= cfg.mistake {
            return (.miss, loss)
        }
        if loss <= cfg.inaccuracy { return (.inaccuracy, loss) }
        if loss <= cfg.mistake { return (.mistake, loss) }
        return (.blunder, loss)
    }
}
