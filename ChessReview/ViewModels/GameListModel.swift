import SwiftUI

@MainActor
final class GameListModel: ObservableObject {
    @Published var games: [ChessComGame] = []
    @Published var loading = false
    @Published var error: String?
    @Published var canLoadMore = false

    let username: String
    private var archives: [URL] = []   // newest first
    private var next = 0

    init(username: String) { self.username = username }

    func reload() async {
        loading = true; error = nil
        defer { loading = false }
        do {
            archives = try await ChessComClient.shared.archives(username: username).reversed()
            games = []; next = 0
            await loadMonths(2)
        } catch { self.error = error.localizedDescription }
    }

    func loadMore() async {
        loading = true; defer { loading = false }
        await loadMonths(2)
    }

    private func loadMonths(_ count: Int) async {
        var loaded = 0
        while loaded < count, next < archives.count {
            do {
                let g = try await ChessComClient.shared.games(in: archives[next])
                games += g.filter { $0.pgn != nil && ($0.rules == nil || $0.rules == "chess") }
                    .sorted { $0.endTime > $1.endTime }
            } catch { self.error = error.localizedDescription; break }
            next += 1; loaded += 1
        }
        canLoadMore = next < archives.count
    }
}
