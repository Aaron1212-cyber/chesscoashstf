import SwiftUI

struct ReviewScreen: View {
    @StateObject private var model: ReviewModel
    @AppStorage("depth") private var depth = 16
    @Environment(\.dismiss) private var dismiss

    init(game: ChessComGame, username: String) {
        _model = StateObject(wrappedValue: ReviewModel(game: game, username: username))
    }

    var body: some View {
        Group {
            switch model.phase {
            case .idle:
                ProgressView().task { model.start(depth: depth) }
            case .analyzing(let p):
                VStack(spacing: 16) {
                    Text("Analysing with Stockfish (depth \(depth))").font(.headline)
                    ProgressView(value: p).tint(Theme.green).padding(.horizontal, 40)
                    Text("\(Int(p * 100))%").font(.title2.monospacedDigit())
                    Button("Cancel", role: .cancel) { model.cancel(); dismiss() }
                }
            case .failed(let msg):
                VStack(spacing: 12) {
                    Text(msg).multilineTextAlignment(.center)
                    Button("Retry") { model.start(depth: depth) }.buttonStyle(.borderedProminent)
                }.padding()
            case .done:
                if let r = model.review { Summary(model: model, review: r) }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
        .foregroundStyle(.white)
        .navigationTitle("Game Review")
        .navigationBarTitleDisplayMode(.inline)
        .onDisappear { if case .analyzing = model.phase { model.cancel() } }
    }
}

private struct Summary: View {
    @ObservedObject var model: ReviewModel
    let review: GameReview
    private let order: [MoveClass] = [.brilliant, .great, .book, .best, .excellent, .good,
                                      .inaccuracy, .mistake, .miss, .blunder]

    private func accBox(_ name: String, _ acc: Double, highlight: Bool) -> some View {
        VStack(spacing: 4) {
            Text(name).font(.footnote).foregroundStyle(.secondary).lineLimit(1)
            Text(String(format: "%.1f", acc))
                .font(.title2.weight(.bold).monospacedDigit())
                .padding(.horizontal, 14).padding(.vertical, 6)
                .background(highlight ? Color.white : Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
                .foregroundStyle(highlight ? Color.black : Color.white)
            Text("≈\(Accuracy.estimatedRating(acc))").font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }

    var body: some View {
        let g = model.game
        let wc = review.counts(white: true), bc = review.counts(white: false)
        ScrollView {
            VStack(spacing: 16) {
                if let o = model.openingName {
                    Text(o).font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
                }
                HStack {
                    accBox(g.white.username, review.accuracyWhite, highlight: true)
                    Text("Accuracy").font(.footnote).foregroundStyle(.secondary)
                    accBox(g.black.username, review.accuracyBlack, highlight: false)
                }
                if let a = g.accuracies {
                    Text(String(format: "Chess.com reported %.1f / %.1f", a.white, a.black))
                        .font(.caption).foregroundStyle(.secondary)
                }
                EvalGraph(wp: review.winPercentWhite, moves: review.moves)
                VStack(spacing: 10) {
                    ForEach(order, id: \.self) { c in
                        HStack {
                            Text(c.title).frame(maxWidth: .infinity, alignment: .leading)
                            Text("\(wc[c] ?? 0)").frame(width: 40).foregroundStyle(c.color)
                            ClassBadge(cls: c, size: 22)
                            Text("\(bc[c] ?? 0)").frame(width: 40).foregroundStyle(c.color)
                        }
                        .font(.callout.weight(.semibold))
                    }
                }
                .padding(14)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 10))

                NavigationLink {
                    ReplayView(model: model)
                } label: {
                    Text("Start Review").font(.title3.weight(.bold)).frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Theme.green, in: RoundedRectangle(cornerRadius: 10))
                        .foregroundStyle(.white)
                }
            }
            .padding()
            .frame(maxWidth: 620)
        }
    }
}
