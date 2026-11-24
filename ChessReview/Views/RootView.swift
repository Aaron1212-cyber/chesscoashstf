import SwiftUI

struct RootView: View {
    @AppStorage("username") private var username = ""

    var body: some View {
        if username.isEmpty {
            SetupView()
        } else {
            NavigationStack { GameListView(username: username) }
                .id(username)
        }
    }
}

struct SetupView: View {
    @AppStorage("username") private var username = ""
    @State private var input = ""
    @State private var busy = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "checkmark.seal.fill").font(.system(size: 54)).foregroundStyle(Theme.green)
            Text("Chess Review").font(.largeTitle.bold())
            Text("Enter your Chess.com username").foregroundStyle(.secondary)
            TextField("username", text: $input)
                .textInputAutocapitalization(.never).autocorrectionDisabled()
                .textFieldStyle(.roundedBorder).frame(maxWidth: 320)
                .onSubmit(save)
            if let e = error { Text(e).foregroundStyle(.red).font(.footnote) }
            Button(action: save) {
                if busy { ProgressView() } else { Text("Continue").fontWeight(.semibold) }
            }
            .buttonStyle(.borderedProminent).tint(Theme.green)
            .disabled(input.trimmingCharacters(in: .whitespaces).isEmpty || busy)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.bg.ignoresSafeArea())
        .foregroundStyle(.white)
    }

    private func save() {
        let name = input.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        busy = true; error = nil
        Task {
            do { try await ChessComClient.shared.validate(username: name); username = name }
            catch { self.error = error.localizedDescription }
            busy = false
        }
    }
}
