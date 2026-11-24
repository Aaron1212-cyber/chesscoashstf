import SwiftUI

struct GameRow: View {
    let game: ChessComGame
    let username: String

    private var icon: String {
        switch game.timeClass {
        case "bullet": return "bolt.fill"
        case "blitz": return "bolt"
        case "rapid": return "timer"
        default: return "sun.max"
        }
    }
    private var outcomeColor: Color {
        switch game.outcome(username) { case .win: return Theme.green; case .draw: return .gray; case .loss: return .red }
    }
    private var outcomeSymbol: String {
        switch game.outcome(username) { case .win: return "plus.square.fill"; case .draw: return "equal.square.fill"; case .loss: return "minus.square.fill" }
    }

    var body: some View {
        let opp = game.opponent(username)
        HStack(spacing: 12) {
            Image(systemName: outcomeSymbol).foregroundStyle(outcomeColor).font(.title3)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: game.isWhite(username) ? "circle" : "circle.fill").font(.caption)
                    Text("\(opp.username) (\(opp.rating))").fontWeight(.semibold)
                }
                HStack(spacing: 6) {
                    Image(systemName: icon)
                    Text(game.timeControl)
                    Text("·")
                    Text(game.date.formatted(date: .abbreviated, time: .omitted))
                }
                .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if let a = game.accuracies {
                Text(String(format: "%.0f%%", game.isWhite(username) ? a.white : a.black))
                    .font(.caption.weight(.semibold)).padding(5)
                    .background(Color.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 5))
            }
        }
        .padding(.vertical, 2)
    }
}

struct GameListView: View {
    let username: String
    @StateObject private var model: GameListModel
    @State private var filter = "all"
    @State private var showSettings = false

    init(username: String) {
        self.username = username
        _model = StateObject(wrappedValue: GameListModel(username: username))
    }

    private var filtered: [ChessComGame] {
        filter == "all" ? model.games : model.games.filter { $0.timeClass == filter }
    }

    var body: some View {
        List {
            Picker("Time class", selection: $filter) {
                Text("All").tag("all"); Text("Rapid").tag("rapid"); Text("Blitz").tag("blitz")
                Text("Bullet").tag("bullet"); Text("Daily").tag("daily")
            }
            .pickerStyle(.segmented)
            .listRowBackground(Color.clear)

            if let e = model.error { Text(e).foregroundStyle(.red) }

            ForEach(filtered) { g in
                NavigationLink { ReviewScreen(game: g, username: username) } label: {
                    GameRow(game: g, username: username)
                }
            }
            if model.canLoadMore {
                Button("Load older games") { Task { await model.loadMore() } }
            }
        }
        .overlay { if model.loading && model.games.isEmpty { ProgressView() } }
        .navigationTitle(username)
        .toolbar {
            Button { showSettings = true } label: { Image(systemName: "gearshape") }
        }
        .sheet(isPresented: $showSettings) { SettingsView() }
        .refreshable { await model.reload() }
        .task { if model.games.isEmpty { await model.reload() } }
    }
}

struct SettingsView: View {
    @AppStorage("depth") private var depth = 16
    @AppStorage("username") private var username = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Engine depth") {
                    Picker("Depth", selection: $depth) {
                        ForEach([12, 14, 16, 18, 20], id: \.self) { Text("\($0)").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Text("Higher = more accurate but slower. Each depth is cached separately.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section {
                    Button("Change account", role: .destructive) { username = ""; dismiss() }
                }
            }
            .navigationTitle("Settings")
            .toolbar { Button("Done") { dismiss() } }
        }
    }
}
