import SwiftData
import SwiftUI

/// 保護者の設定画面（#10）: 子ども・やること・始める時刻・家の出発時刻を登録する。
/// 保存できるかの判断は `ChildDraft`、保存は `SettingsStore` が行う。
struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Child.sortOrder) private var children: [Child]

    /// 開いている入力画面。`child` が nil なら新しい子
    private struct Editing: Identifiable {
        let id = UUID()
        let child: Child?
    }

    @State private var editing: Editing? = nil
    /// 出発時刻の入力欄。開いたときに保存されている値を入れる
    @State private var departure = Date.now
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    DatePicker("家を出る時刻", selection: $departure, displayedComponents: .hourAndMinute)
                }

                Section {
                    ForEach(children) { child in
                        Button {
                            editing = Editing(child: child)
                        } label: {
                            row(child)
                        }
                        .foregroundStyle(.primary)
                    }
                    .onMove { source, destination in
                        perform { try $0.moveChildren(from: source, to: destination) }
                    }

                    if ChildRoster.canAdd(currentCount: children.count) {
                        Button("子どもを足す") { editing = Editing(child: nil) }
                    } else {
                        Text(SettingsStore.rosterFullMessage)
                            .foregroundStyle(.secondary)
                    }
                } header: {
                    Text("子ども")
                } footer: {
                    Text("名前を押すと、やることや時刻を直せます。")
                }
            }
            .navigationTitle("設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("とじる") { dismiss() }
                }
                if children.count > 1 {
                    ToolbarItem(placement: .primaryAction) { EditButton() }
                }
            }
            .sheet(item: $editing) { editing in
                ChildEditorView(child: editing.child, usedColorNames: children.map(\.colorName))
            }
            .alert("保存できませんでした。もう一度試してください", isPresented: $saveFailed) {
                Button("とじる", role: .cancel) {}
            }
        }
        .onAppear {
            perform { departure = MinuteOfDay.date(try $0.household().departureMinuteOfDay, calendar: .current) }
        }
        .onChange(of: departure) { _, newValue in
            perform { try $0.setDeparture(minuteOfDay: MinuteOfDay.minute(of: newValue, calendar: .current)) }
        }
    }

    private func row(_ child: Child) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(AppPalette.child(named: child.colorName).color)
                .frame(width: 24, height: 24)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(child.name)
                    .font(.headline)
                Text("\(RaceBoardText.time(minuteOfDay: child.startMinuteOfDay)) から \(child.preparationMinutes) 分・やること \(child.tasks.count) こ")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func perform(_ change: (SettingsStore) throws -> Void) {
        do {
            try change(SettingsStore(context: context))
        } catch {
            saveFailed = true
        }
    }
}

/// 子ども 1 人の入力
private struct ChildEditorView: View {
    /// 直す子。nil なら新しく足す
    let child: Child?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    /// 開いたときの内容（変えたかどうかを比べる）
    @State private var original: ChildDraft
    @State private var draft: ChildDraft
    /// 始める時刻の入力欄。変えたら `draft` に分で写す
    @State private var start: Date
    @State private var editMode = EditMode.inactive
    @State private var isConfirmingDelete = false
    @State private var errorMessage = ""
    @State private var isShowingError = false

    init(child: Child?, usedColorNames: [String]) {
        self.child = child
        let initial = child.map { ChildDraft(child: $0) }
            ?? ChildDraft(colorName: ChildColor.firstUnused(in: usedColorNames).rawValue)
        _original = State(initialValue: initial)
        _draft = State(initialValue: initial)
        _start = State(initialValue: MinuteOfDay.date(initial.startMinuteOfDay, calendar: .current))
    }

    var body: some View {
        NavigationStack {
            List {
                Section("子ども") {
                    TextField("名前（ひらがなが おすすめ）", text: $draft.name)
                    Picker("色", selection: $draft.colorName) {
                        ForEach(ChildColor.allCases, id: \.rawValue) { color in
                            Text(color.label).tag(color.rawValue)
                        }
                    }
                }

                Section("時間") {
                    DatePicker("始める時刻", selection: $start, displayedComponents: .hourAndMinute)
                    Stepper(value: $draft.preparationMinutes, in: ChildDraft.preparationRange, step: 5) {
                        Text("準備の目安 \(draft.preparationMinutes) 分")
                    }
                }

                taskSection

                if !draft.remainingTemplates.isEmpty {
                    Section("ひな形から足す") {
                        ForEach(draft.remainingTemplates, id: \.self) { template in
                            Button {
                                draft.addTask(named: template)
                            } label: {
                                Label(template, systemImage: "plus.circle")
                            }
                        }
                    }
                }

                if child != nil {
                    Section {
                        Button("この子を消す", role: .destructive) { isConfirmingDelete = true }
                    }
                }
            }
            .environment(\.editMode, $editMode)
            .navigationTitle(child == nil ? "子どもを足す" : "子どもを直す")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("やめる") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存", action: save)
                }
            }
            .confirmationDialog("この子を消しますか？", isPresented: $isConfirmingDelete, titleVisibility: .visible) {
                Button("消す", role: .destructive, action: delete)
                Button("やめる", role: .cancel) {}
            } message: {
                Text("やることと、これまでの記録も消えます。元には戻せません。")
            }
            .alert(errorMessage, isPresented: $isShowingError) {
                Button("とじる", role: .cancel) {}
            }
        }
        .onChange(of: start) { _, newValue in
            draft.startMinuteOfDay = MinuteOfDay.minute(of: newValue, calendar: .current)
        }
        // 書いている途中で、下に払って閉じて消えないようにする
        .interactiveDismissDisabled(draft != original)
    }

    private var taskSection: some View {
        Section {
            ForEach(draft.tasks) { task in
                Text(task.name)
            }
            .onMove { draft.moveTasks(from: $0, to: $1) }
            .onDelete { draft.removeTasks(at: $0) }

            HStack {
                TextField("やることを書く", text: $draft.newTaskName)
                    .onSubmit { draft.addTypedTask() }
                Button("足す") { draft.addTypedTask() }
                    .buttonStyle(.borderless)
            }
        } header: {
            HStack {
                Text("やること")
                Spacer()
                if !draft.tasks.isEmpty {
                    Button(editMode.isEditing ? "おわる" : "並べ替え・消す") {
                        withAnimation { editMode = editMode.isEditing ? .inactive : .active }
                    }
                    .font(.footnote)
                }
            }
        } footer: {
            if draft.tasks.isEmpty {
                Text("やることが無いと、レースに進み具合が出ません。")
            }
        }
    }

    private func save() {
        do {
            try SettingsStore(context: context).save(draft, to: child)
            dismiss()
        } catch SettingsError.missingName {
            showError(ChildDraft.missingNameMessage)
        } catch SettingsError.rosterFull {
            showError(SettingsStore.rosterFullMessage)
        } catch {
            showError("保存できませんでした。もう一度試してください")
        }
    }

    private func showError(_ message: String) {
        errorMessage = message
        isShowingError = true
    }

    private func delete() {
        guard let child else { return }
        do {
            try SettingsStore(context: context).delete(child)
            dismiss()
        } catch {
            showError("消せませんでした。もう一度試してください")
        }
    }
}

#if DEBUG
#Preview {
    SettingsView()
        .modelContainer(for: [Child.self, ChoreTask.self, DayRecord.self, Household.self], inMemory: true)
}
#endif
