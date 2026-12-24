import Foundation
import SwiftData
import SwiftUI

enum SettingsError: Error, Equatable {
    case missingName
    case rosterFull
}

/// 設定画面からの登録・変更・削除。保存に失敗したら、変える前に戻してからエラーを投げる
@MainActor
struct SettingsStore {
    /// 出発時刻をまだ決めていないときの最初の値（7:30）
    static let defaultDepartureMinuteOfDay = 450
    /// 3 人いるときに、足すボタンの代わりに出す
    static let rosterFullMessage = "\(ChildRoster.maxChildren) にんまで"

    let context: ModelContext

    /// 並び順どおりの子ども
    func children() throws -> [Child] {
        try context.fetch(FetchDescriptor<Child>()).sorted { $0.sortOrder < $1.sortOrder }
    }

    /// 入力を保存する。`child` が nil なら新しく足す
    func save(_ draft: ChildDraft, to child: Child?) throws {
        // 「足す」を押さずに保存しても、書いたやることが消えないようにする
        var draft = draft
        draft.addTypedTask()
        guard draft.canSave else { throw SettingsError.missingName }

        let target: Child
        if let child {
            target = child
            target.name = draft.cleanedName
            target.colorName = draft.colorName
            target.startMinuteOfDay = draft.startMinuteOfDay
            target.preparationMinutes = draft.preparationMinutes
        } else {
            let current = try children()
            guard ChildRoster.canAdd(currentCount: current.count) else { throw SettingsError.rosterFull }
            target = Child(
                name: draft.cleanedName,
                colorName: draft.colorName,
                sortOrder: (current.last?.sortOrder ?? -1) + 1,
                startMinuteOfDay: draft.startMinuteOfDay,
                preparationMinutes: draft.preparationMinutes
            )
            context.insert(target)
        }
        apply(draft.tasks, to: target)
        try commit()
    }

    /// 子どもを消す。やることと記録も一緒に消える（`Child` の cascade）
    func delete(_ child: Child) throws {
        let rest = try children().filter { $0.persistentModelID != child.persistentModelID }
        context.delete(child)
        renumber(rest)
        try commit()
    }

    func moveChildren(from source: IndexSet, to destination: Int) throws {
        var ordered = try children()
        ordered.move(fromOffsets: source, toOffset: destination)
        renumber(ordered)
        try commit()
    }

    /// 家の設定（1 件だけ）。無ければ最初の値で作る
    @discardableResult
    func household() throws -> Household {
        if let existing = try context.fetch(FetchDescriptor<Household>()).first { return existing }
        let created = Household(departureMinuteOfDay: Self.defaultDepartureMinuteOfDay)
        context.insert(created)
        try commit()
        return created
    }

    func setDeparture(minuteOfDay: Int) throws {
        try household().departureMinuteOfDay = minuteOfDay
        try commit()
    }

    /// 入力のとおりに、やることを足す・直す・消す。残ったものの ID は変えない
    private func apply(_ drafts: [TaskDraft], to child: Child) {
        let keptIDs = Set(drafts.map(\.id))
        let removed = child.tasks.filter { !keptIDs.contains($0.id) }
        child.tasks.removeAll { !keptIDs.contains($0.id) }
        for task in removed {
            context.delete(task)
        }
        for (order, draft) in drafts.enumerated() {
            if let task = child.tasks.first(where: { $0.id == draft.id }) {
                task.name = draft.name
                task.sortOrder = order
            } else {
                let task = ChoreTask(id: draft.id, name: draft.name, sortOrder: order)
                context.insert(task)
                child.tasks.append(task)
            }
        }
    }

    private func renumber(_ children: [Child]) {
        for (order, child) in children.enumerated() {
            child.sortOrder = order
        }
    }

    private func commit() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
