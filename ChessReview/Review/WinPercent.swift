import Foundation

enum WinPercent {
    static func fromCP(_ cp: Double) -> Double {
        50 + 50 * (2 / (1 + exp(-0.00368208 * cp)) - 1)
    }
    /// Win% (0...100) for the side the score is expressed for.
    static func from(_ s: Score) -> Double {
        if let m = s.mate { return m > 0 ? 100 : 0 }
        return fromCP(Double(s.cp ?? 0))
    }
}
