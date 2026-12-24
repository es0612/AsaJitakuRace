import Foundation
import SwiftUI

/// 0 時からの分と、時刻の入力欄（`DatePicker`）が使う `Date` の行き来
enum MinuteOfDay {
    static let range = 0...(24 * 60 - 1)

    /// 入力欄に渡す時刻。夏時間の切り替わる日を避けるため、今日ではなく決まった日（2001-01-01 ごろ）の時刻にする
    static func date(_ minute: Int, calendar: Calendar) -> Date {
        let clamped = min(max(minute, range.lowerBound), range.upperBound)
        let day = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        return calendar.date(bySettingHour: clamped / 60, minute: clamped % 60, second: 0, of: day) ?? day
    }

    /// 入力欄の時刻を、0 時からの分にする（日付と秒は見ない）
    static func minute(of date: Date, calendar: Calendar) -> Int {
        calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }
}

/// 子どもの色。`rawValue` を `Child.colorName` に入れる
enum ChildColor: String, CaseIterable, Sendable {
    case blue, orange, green

    var label: String {
        switch self {
        case .blue: "あお"
        case .orange: "オレンジ"
        case .green: "みどり"
        }
    }

    /// 新しい子の最初の色。まだ使っていない色を先に選ぶ
    static func firstUnused(in usedNames: [String]) -> ChildColor {
        allCases.first { !usedNames.contains($0.rawValue) } ?? .blue
    }
}

/// 入力中のやること 1 つ。保存済みのものは `ChoreTask.id` を引き継ぐので、名前や並びを変えても今日の「済み」が残る
struct TaskDraft: Identifiable, Equatable, Sendable {
    var id = UUID()
    var name: String
}

/// 設定画面で入力中の子ども 1 人。保存できるかの判断と、やることの足し方・並べ方を持つ
struct ChildDraft: Equatable, Sendable {
    /// やることのひな形
    static let taskTemplates = ["かおを あらう", "きがえる", "あさごはん", "はみがき", "ランドセル"]
    /// 準備の目安の時間（分）で選べる範囲
    static let preparationRange = 5...120
    static let missingNameMessage = "名前を入れてください"

    var name = ""
    var colorName = ChildColor.blue.rawValue
    /// 始める時刻（6:50）
    var startMinuteOfDay = 410
    var preparationMinutes = 30
    private(set) var tasks: [TaskDraft] = []
    /// やることの入力欄（まだ「足す」を押していない文字）
    var newTaskName = ""

    /// 前後の空白を除いた名前
    var cleanedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var canSave: Bool { !cleanedName.isEmpty }

    /// まだ足していないひな形
    var remainingTemplates: [String] {
        Self.taskTemplates.filter { template in !tasks.contains { $0.name == template } }
    }

    /// やることを最後に足す。空白だけの名前は足さない
    mutating func addTask(named name: String) {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        tasks.append(TaskDraft(name: cleaned))
    }

    /// 入力欄の文字をやることに足し、欄を空にする
    mutating func addTypedTask() {
        addTask(named: newTaskName)
        newTaskName = ""
    }

    mutating func moveTasks(from source: IndexSet, to destination: Int) {
        tasks.move(fromOffsets: source, toOffset: destination)
    }

    mutating func removeTasks(at offsets: IndexSet) {
        tasks.remove(atOffsets: offsets)
    }
}

extension ChildDraft {
    /// 登録済みの子どもを直すときの入力
    init(child: Child) {
        self.init(
            name: child.name,
            colorName: child.colorName,
            startMinuteOfDay: child.startMinuteOfDay,
            preparationMinutes: child.preparationMinutes,
            tasks: child.tasks
                .sorted { $0.sortOrder < $1.sortOrder }
                .map { TaskDraft(id: $0.id, name: $0.name) }
        )
    }
}
