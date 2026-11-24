import SwiftUI

extension MoveClass {
    var title: String { rawValue.capitalized }

    var color: Color {
        switch self {
        case .brilliant: return Color(red: 0.10, green: 0.75, blue: 0.70)
        case .great: return Color(red: 0.36, green: 0.55, blue: 0.80)
        case .best: return Color(red: 0.51, green: 0.71, blue: 0.27)
        case .excellent: return Color(red: 0.51, green: 0.71, blue: 0.27)
        case .good: return Color(red: 0.55, green: 0.65, blue: 0.45)
        case .book: return Color(red: 0.72, green: 0.52, blue: 0.35)
        case .inaccuracy: return Color(red: 0.96, green: 0.76, blue: 0.20)
        case .mistake: return Color(red: 0.95, green: 0.58, blue: 0.20)
        case .miss: return Color(red: 0.90, green: 0.35, blue: 0.35)
        case .blunder: return Color(red: 0.85, green: 0.20, blue: 0.20)
        }
    }

    var symbolText: String? {
        switch self {
        case .brilliant: return "!!"
        case .great: return "!"
        case .inaccuracy: return "?!"
        case .mistake: return "?"
        case .blunder: return "??"
        case .miss: return "✕"
        default: return nil
        }
    }

    var sfSymbol: String? {
        switch self {
        case .best: return "star.fill"
        case .excellent: return "hand.thumbsup.fill"
        case .good: return "checkmark"
        case .book: return "book.fill"
        default: return nil
        }
    }

    /// Classes that get an icon on the board / in the move list.
    var isNotable: Bool {
        switch self {
        case .brilliant, .great, .book, .inaccuracy, .mistake, .miss, .blunder: return true
        default: return false
        }
    }

    var isBad: Bool { [.inaccuracy, .mistake, .miss, .blunder].contains(self) }
}

struct ClassBadge: View {
    let cls: MoveClass
    var size: CGFloat = 22
    var body: some View {
        ZStack {
            Circle().fill(cls.color)
            if let t = cls.symbolText {
                Text(t).font(.system(size: size * 0.5, weight: .heavy)).foregroundStyle(.white)
            } else if let s = cls.sfSymbol {
                Image(systemName: s).font(.system(size: size * 0.5, weight: .bold)).foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
    }
}

enum Theme {
    static let bg = Color(red: 0.03, green: 0.09, blue: 0.17)
    static let card = Color(white: 1, opacity: 0.06)
    static let light = Color(red: 0.82, green: 0.89, blue: 0.95)
    static let dark = Color(red: 0.35, green: 0.55, blue: 0.75)
    static let green = Color(red: 0.51, green: 0.71, blue: 0.27)
}

struct EvalBar: View {
    let whiteWP: Double
    let flipped: Bool
    var body: some View {
        GeometryReader { g in
            ZStack(alignment: flipped ? .top : .bottom) {
                Color(white: 0.22)
                Rectangle().fill(.white).frame(height: g.size.height * whiteWP / 100)
            }
            .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .animation(.easeOut(duration: 0.25), value: whiteWP)
    }
}
