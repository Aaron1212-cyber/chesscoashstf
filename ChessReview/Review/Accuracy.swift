import Foundation

/// Lichess-style accuracy: mean of volatility-weighted mean and harmonic mean.
enum Accuracy {
    static func perMove(loss: Double) -> Double {
        min(100, max(0, 103.1668 * exp(-0.04354 * loss) - 3.1669))
    }

    private static func stddev(_ xs: [Double]) -> Double {
        let m = xs.reduce(0, +) / Double(xs.count)
        return (xs.map { ($0 - m) * ($0 - m) }.reduce(0, +) / Double(xs.count)).squareRoot()
    }

    /// wpWhite: per position (plies + 1). losses: per ply.
    static func game(wpWhite: [Double], losses: [Double]) -> (white: Double, black: Double) {
        let n = wpWhite.count
        guard n > 1, losses.count == n - 1 else { return (0, 0) }
        let win = min(8, max(2, n / 10))
        var windows: [[Double]] = Array(repeating: Array(wpWhite[0..<min(win, n)]), count: max(0, win - 2))
        if n >= win { for s in 0...(n - win) { windows.append(Array(wpWhite[s..<s + win])) } }
        let weights = windows.map { max(0.5, stddev($0)) }

        func side(_ white: Bool) -> Double {
            var wsum = 0.0, asum = 0.0, inv = 0.0, cnt = 0.0
            for (i, l) in losses.enumerated() where (i % 2 == 0) == white {
                let a = max(0.1, perMove(loss: l))
                let w = weights[min(i, weights.count - 1)]
                wsum += w; asum += a * w; inv += 1 / a; cnt += 1
            }
            guard cnt > 0 else { return 100 }
            return (asum / wsum + cnt / inv) / 2
        }
        return (side(true), side(false))
    }

    /// Rough accuracy -> rating guess (not Chess.com's CAPS). Display as "≈".
    static func estimatedRating(_ acc: Double) -> Int {
        let pts: [(Double, Double)] = [(0, 100), (40, 300), (55, 600), (65, 900), (75, 1200),
                                       (85, 1600), (92, 2000), (97, 2500), (100, 2800)]
        for i in 1..<pts.count where acc <= pts[i].0 {
            let (a0, r0) = pts[i - 1], (a1, r1) = pts[i]
            let r = r0 + (r1 - r0) * (acc - a0) / (a1 - a0)
            return Int((r / 50).rounded()) * 50
        }
        return 2800
    }
}
