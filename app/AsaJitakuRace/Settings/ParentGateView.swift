import SwiftUI

/// 設定のシートの中身。足し算に答えると、同じシートの中で設定に変わる
struct ParentSheet: View {
    @State private var isUnlocked: Bool

    init(entry: ParentEntry) {
        _isUnlocked = State(initialValue: entry == .settings)
    }

    var body: some View {
        if isUnlocked {
            SettingsView()
        } else {
            ParentGateView { isUnlocked = true }
        }
    }
}

/// 大人かどうかを確かめる足し算
private struct ParentGateView: View {
    let onPass: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var gate = ParentGate.random()
    @State private var answer = ""
    @State private var isWrong = false
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(gate.question)
                        .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                    TextField("答え", text: $answer)
                        .keyboardType(.numberPad)
                        .font(.title2)
                        .focused($isFocused)
                    Button("設定をひらく", action: check)
                        .disabled(answer.isEmpty)
                } header: {
                    Text("ここからは おとなの ひとが つかいます")
                } footer: {
                    if isWrong {
                        Text("答えがちがいます。もう一度どうぞ")
                    }
                }
            }
            .navigationTitle("おとなの せってい")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("とじる") { dismiss() }
                }
            }
            .onAppear { isFocused = true }
        }
    }

    private func check() {
        if gate.accepts(answer) {
            onPass()
        } else {
            isWrong = true
            answer = ""
            gate = .random()
        }
    }
}
