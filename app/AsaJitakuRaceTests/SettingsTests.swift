import Foundation
import SwiftData
import Testing
@testable import AsaJitakuRace

private let tokyo: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
}()

// MARK: - 時刻の入力

struct MinuteOfDayTests {
    @Test func 分と時刻を行き来しても変わらない() {
        for minute in [0, 410, 455, 24 * 60 - 1] {
            #expect(MinuteOfDay.minute(of: MinuteOfDay.date(minute, calendar: tokyo), calendar: tokyo) == minute)
        }
    }

    @Test func 日付と秒は見ない() {
        let date = tokyo.date(from: DateComponents(year: 2026, month: 12, day: 31, hour: 6, minute: 50, second: 59))!
        #expect(MinuteOfDay.minute(of: date, calendar: tokyo) == 410)
    }

    @Test func 一日の外の分は端に寄せる() {
        #expect(MinuteOfDay.minute(of: MinuteOfDay.date(-5, calendar: tokyo), calendar: tokyo) == 0)
        #expect(MinuteOfDay.minute(of: MinuteOfDay.date(2000, calendar: tokyo), calendar: tokyo) == 24 * 60 - 1)
    }
}

// MARK: - 入力中の子ども

struct ChildDraftTests {
    @Test func 名前が空白だけなら保存できない() {
        #expect(!ChildDraft(name: " \u{3000}").canSave)
        #expect(ChildDraft(name: " はると ").cleanedName == "はると")
    }

    @Test func やることは最後に足し_空白だけなら足さない() {
        var draft = ChildDraft()
        draft.addTask(named: " はみがき ")
        draft.addTask(named: " \u{3000}")
        draft.newTaskName = "みずを のむ"
        draft.addTypedTask()
        #expect(draft.tasks.map(\.name) == ["はみがき", "みずを のむ"])
        #expect(draft.newTaskName.isEmpty)
    }

    @Test func 足したひな形は候補から消え_やることを消すと戻る() {
        var draft = ChildDraft()
        #expect(draft.remainingTemplates == ["かおを あらう", "きがえる", "あさごはん", "はみがき", "ランドセル"])
        draft.addTask(named: "きがえる")
        #expect(draft.remainingTemplates == ["かおを あらう", "あさごはん", "はみがき", "ランドセル"])
        draft.removeTasks(at: IndexSet(integer: 0))
        #expect(draft.remainingTemplates.count == 5)
    }

    @Test func やることを並べ替える() {
        var draft = ChildDraft()
        ["あ", "い", "う"].forEach { draft.addTask(named: $0) }
        draft.moveTasks(from: IndexSet(integer: 2), to: 0)
        #expect(draft.tasks.map(\.name) == ["う", "あ", "い"])
        draft.moveTasks(from: IndexSet(integer: 0), to: 2)
        #expect(draft.tasks.map(\.name) == ["あ", "う", "い"])
    }

    @Test func 新しい子の色はまだ使っていない色() {
        #expect(ChildColor.firstUnused(in: []) == .blue)
        #expect(ChildColor.firstUnused(in: ["blue", "green"]) == .orange)
        #expect(ChildColor.firstUnused(in: ["blue", "green", "orange"]) == .blue)
    }
}

// MARK: - 設定への入り方

struct ParentGateTests {
    @Test func 足し算が合えば通り_違えば通らない() {
        let gate = ParentGate(left: 17, right: 8)
        #expect(gate.question == "17 + 8 は？")
        #expect(gate.accepts("25"))
        #expect(gate.accepts(" ２５ "))
        #expect(!gate.accepts("24"))
        #expect(!gate.accepts(""))
    }

    @Test func 問題はくり上がりのある足し算() {
        for _ in 0..<50 {
            let gate = ParentGate.random()
            #expect(gate.left % 10 + gate.right >= 10)
        }
    }

    @Test func 子どもがいない初回だけそのまま設定を開く() {
        #expect(ParentEntry.initial(childCount: 0) == .settings)
        #expect(ParentEntry.initial(childCount: 1) == .gate)
    }
}

// MARK: - 保存（SwiftData はメモリの中だけ）

@MainActor
struct SettingsStoreTests {
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }
    private var store: SettingsStore { SettingsStore(context: context) }

    init() throws {
        container = try ModelContainer(
            for: Child.self, ChoreTask.self, DayRecord.self, Household.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func draft(_ name: String, tasks: [String] = []) -> ChildDraft {
        var draft = ChildDraft(name: name)
        tasks.forEach { draft.addTask(named: $0) }
        return draft
    }

    private func taskNames(_ child: Child) -> [String] {
        child.tasks.sorted { $0.sortOrder < $1.sortOrder }.map(\.name)
    }

    @Test func 入力した内容で子どもを足す() throws {
        var input = draft(" はると ", tasks: ["かおを あらう", "はみがき"])
        input.colorName = "green"
        input.startMinuteOfDay = 400
        input.preparationMinutes = 25
        input.newTaskName = "ランドセル" // 「足す」を押していない
        try store.save(input, to: nil)

        let child = try #require(try store.children().first)
        #expect(child.name == "はると")
        #expect(child.colorName == "green")
        #expect(child.startMinuteOfDay == 400)
        #expect(child.preparationMinutes == 25)
        #expect(taskNames(child) == ["かおを あらう", "はみがき", "ランドセル"])
    }

    @Test func 名前が無ければ保存しない() throws {
        #expect(throws: SettingsError.missingName) { try store.save(draft(" "), to: nil) }
        #expect(try store.children().isEmpty)
    }

    @Test func 三人まで足せて_四人目は足せない() throws {
        for name in ["はると", "ゆい", "そうた"] {
            try store.save(draft(name), to: nil)
        }
        #expect(throws: SettingsError.rosterFull) { try store.save(draft("めい"), to: nil) }
        #expect(try store.children().map(\.name) == ["はると", "ゆい", "そうた"])
        #expect(SettingsStore.rosterFullMessage == "3 にんまで")
    }

    @Test func 三人いても登録済みの子は直せる() throws {
        for name in ["はると", "ゆい", "そうた"] {
            try store.save(draft(name), to: nil)
        }
        let child = try store.children()[1]
        var input = ChildDraft(child: child)
        input.name = "ゆいか"
        try store.save(input, to: child)
        #expect(try store.children().map(\.name) == ["はると", "ゆいか", "そうた"])
    }

    @Test func やることを直しても残したものの今日の済みは消えない() throws {
        try store.save(draft("はると", tasks: ["かおを あらう", "きがえる", "はみがき"]), to: nil)
        let child = try #require(try store.children().first)
        let doneID = try #require(child.tasks.first { $0.name == "はみがき" }?.id)

        var input = ChildDraft(child: child)
        input.moveTasks(from: IndexSet(integer: 2), to: 0)
        input.removeTasks(at: IndexSet(integer: 1))
        input.addTask(named: "ランドセル")
        try store.save(input, to: child)

        #expect(taskNames(child) == ["はみがき", "きがえる", "ランドセル"])
        #expect(child.tasks.first { $0.name == "はみがき" }?.id == doneID)
        #expect(try context.fetchCount(FetchDescriptor<ChoreTask>()) == 3)
    }

    @Test func 子どもを消すとその子のやることと記録だけが消え_並び順は詰まる() throws {
        for name in ["はると", "ゆい", "そうた"] {
            try store.save(draft(name, tasks: ["はみがき", "ランドセル"]), to: nil)
        }
        for child in try store.children() {
            let record = DayRecord(day: Date(timeIntervalSince1970: 0))
            context.insert(record)
            child.records.append(record)
        }
        try context.save()

        try store.delete(try store.children()[1])

        let rest = try store.children()
        #expect(rest.map(\.name) == ["はると", "そうた"])
        #expect(rest.map(\.sortOrder) == [0, 1])
        #expect(try context.fetchCount(FetchDescriptor<ChoreTask>()) == 4)
        #expect(try context.fetchCount(FetchDescriptor<DayRecord>()) == 2)
    }

    @Test func 子どもを並べ替える() throws {
        for name in ["はると", "ゆい", "そうた"] {
            try store.save(draft(name), to: nil)
        }
        try store.moveChildren(from: IndexSet(integer: 2), to: 0)
        #expect(try store.children().map(\.name) == ["そうた", "はると", "ゆい"])
    }

    @Test func 出発時刻は一件だけ持つ() throws {
        try store.household()
        #expect(try store.household().departureMinuteOfDay == 450)
        try store.setDeparture(minuteOfDay: 455)
        let saved = try context.fetch(FetchDescriptor<Household>())
        #expect(saved.map(\.departureMinuteOfDay) == [455])
    }
}
