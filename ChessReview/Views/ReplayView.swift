import SwiftUI

struct MoveListView: View {
    let moves: [ReviewedMove]
    let ply: Int
    let onSelect: (Int) -> Void

    private func cell(_ i: Int) -> some View {
        let m = moves[i]
        return Button { onSelect(i + 1) } label: {
            HStack(spacing: 4) {
                if m.moveClass.isNotable { ClassBadge(cls: m.moveClass, size: 16) }
                Text(m.san).font(.system(.callout, design: .monospaced).weight(.semibold))
            }
            .padding(.horizontal, 6).padding(.vertical, 3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(ply == i + 1 ? Color.white.opacity(0.2) : Color.clear, in: RoundedRectangle(cornerRadius: 5))
            .foregroundStyle(m.moveClass.isBad ? m.moveClass.color : .white)
        }
        .buttonStyle(.plain)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 2) {
                    ForEach(0..<(moves.count + 1) / 2, id: \.self) { row in
                        HStack(spacing: 4) {
                            Text("\(row + 1).").font(.callout).foregroundStyle(.secondary).frame(width: 30, alignment: .trailing)
                            cell(2 * row)
                            if 2 * row + 1 < moves.count { cell(2 * row + 1) } else { Spacer().frame(maxWidth: .infinity) }
                        }
                        .id(row)
                    }
                }
            }
            .onChange(of: ply) { _, new in
                withAnimation { proxy.scrollTo(max(0, (new - 1) / 2), anchor: .center) }
            }
        }
    }
}

struct ReplayView: View {
    @ObservedObject var model: ReviewModel
    @State private var ply = 0
    @State private var flipped: Bool
    @State private var playing = false
    @Environment(\.dismiss) private var dismiss
    private let timer = Timer.publish(every: 0.9, on: .main, in: .common).autoconnect()

    init(model: ReviewModel) {
        self.model = model
        _flipped = State(initialValue: !model.userIsWhite)
    }

    private var parsed: ParsedGame { model.parsed! }
    private var review: GameReview { model.review! }
    private var total: Int { review.moves.count }
    private var lastMove: Move? { ply > 0 ? parsed.moves[ply - 1] : nil }
    private var current: ReviewedMove? { ply > 0 ? review.moves[ply - 1] : nil }

    private var bestMove: Move? {
        guard let c = current, c.moveClass.isBad, let uci = c.bestUCI else { return nil }
        return parsed.positions[ply - 1].move(fromUCI: uci)
    }
    private var bestSAN: String? {
        guard let m = bestMove else { return nil }
        return parsed.positions[ply - 1].san(m)
    }

    private var coachText: String {
        guard let c = current else { return "Let's review the game. Step through the moves." }
        var s: String
        switch c.moveClass {
        case .brilliant: s = "\(c.san) is brilliant!"
        case .great: s = "\(c.san) is a great move."
        case .best: s = "\(c.san) is the best move."
        case .excellent: s = "\(c.san) is excellent."
        case .good: s = "\(c.san) is good."
        case .book: s = "\(c.san) is a book move."
        case .inaccuracy: s = "\(c.san) is an inaccuracy."
        case .mistake: s = "\(c.san) is a mistake."
        case .miss: s = "\(c.san) misses a chance."
        case .blunder: s = "\(c.san) is a blunder."
        }
        if let b = bestSAN { s += " Best was \(b)." }
        return s
    }

    private func go(_ p: Int) { ply = max(0, min(total, p)) }

    private func playerBar(white: Bool) -> some View {
        let p = white ? model.game.white : model.game.black
        return HStack {
            Text(p.username).fontWeight(.semibold)
            Text("(\(p.rating))").foregroundStyle(.secondary)
            Spacer()
        }
        .font(.callout)
    }

    private var boardArea: some View {
        HStack(spacing: 6) {
            EvalBar(whiteWP: review.winPercentWhite[ply], flipped: flipped).frame(width: 14)
            VStack(spacing: 4) {
                playerBar(white: flipped)
                BoardView(position: parsed.positions[ply], flipped: flipped, lastMove: lastMove,
                          badge: current.flatMap { $0.moveClass.isNotable ? $0.moveClass : nil }, arrow: bestMove)
                playerBar(white: !flipped)
            }
        }
    }

    private var panel: some View {
        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                if let c = current { ClassBadge(cls: c.moveClass, size: 26) }
                Text(coachText).font(.callout)
                Spacer(minLength: 0)
                Text(model.evals[ply].whiteText(whiteToMove: ply % 2 == 0))
                    .font(.system(.callout, design: .monospaced).weight(.bold))
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Color.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 5))
            }
            .padding(10)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))

            EvalGraph(wp: review.winPercentWhite, moves: review.moves, current: ply, onSelect: go)

            MoveListView(moves: review.moves, ply: ply, onSelect: go)

            HStack(spacing: 22) {
                Button { go(0) } label: { Image(systemName: "backward.end.fill") }
                Button { go(ply - 1) } label: { Image(systemName: "chevron.left") }
                Button { playing.toggle() } label: { Image(systemName: playing ? "pause.fill" : "play.fill") }
                Button { go(ply + 1) } label: { Image(systemName: "chevron.right") }
                Button { go(total) } label: { Image(systemName: "forward.end.fill") }
                Button { flipped.toggle() } label: { Image(systemName: "arrow.up.arrow.down") }
            }
            .font(.title3)
            .padding(.vertical, 6)
        }
    }

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height * 1.15
            Group {
                if wide {
                    HStack(alignment: .top, spacing: 12) {
                        boardArea.frame(width: min(geo.size.height - 16, geo.size.width * 0.6))
                        panel
                    }
                } else {
                    VStack(spacing: 8) { boardArea; panel }
                }
            }
            .padding(8)
        }
        .background(Theme.bg.ignoresSafeArea())
        .foregroundStyle(.white)
        .navigationTitle("Game Review")
        .navigationBarTitleDisplayMode(.inline)
        .onReceive(timer) { _ in
            guard playing else { return }
            if ply < total { ply += 1 } else { playing = false }
        }
    }
}
