import Foundation
import SwiftData
import Testing
@testable import AsaJitakuRace

/// 日付を組み立てるための固定の暦（日本時間）
private let tokyo: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
}()

private func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
    tokyo.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

// MARK: - 表示と済み／戻すの計算（SwiftData なし）

struct PreparationLogicTests {
    @Test func 見出しは子どもの名前のじゅんび() {
        #expect(PreparationLogic.title(childName: "はると") == "はるとの じゅんび")
    }

    @Test func 残りがあればあとNこ_全部済んだらぜんぶできた() {
        #expect(PreparationLogic.headline(for: ProgressSummary(done: 2, total: 5)) == "あと 3 こ")
        #expect(PreparationLogic.headline(for: ProgressSummary(done: 5, total: 5)) == "ぜんぶ できた！")
    }

    @Test func まだの行を押すと済みになり_もう一度押すと戻る() {
        let a = UUID(), b = UUID()
        let once = PreparationLogic.toggled(b, in: [a])
        #expect(once == [a, b])
        let twice = PreparationLogic.toggled(b, in: once)
        #expect(twice == [a])
    }

    @Test func 行は並び順どおりで_済んだかが付く() {
        let a = UUID(), b = UUID(), c = UUID()
        let rows = PreparationLogic.rows(
            tasks: [(id: c, name: "はみがき", sortOrder: 2), (id: a, name: "かおを あらう", sortOrder: 0), (id: b, name: "あさごはん", sortOrder: 1)],
            doneTaskIDs: [a]
        )
        #expect(rows.map(\.name) == ["かおを あらう", "あさごはん", "はみがき"])
        #expect(rows.map(\.isDone) == [true, false, false])
    }

    @Test func 読み上げは状態まで読む() {
        let id = UUID()
        #expect(PreparationRow(id: id, name: "かおを あらう", isDone: true).accessibilityLabel == "かおを あらう、済み")
        #expect(PreparationRow(id: id, name: "かおを あらう", isDone: false).accessibilityLabel == "かおを あらう、まだ")
    }

    @Test func はじめて押した時刻が始めた時刻になり_済みが残っていれば戻しても消えない() {
        let first = at(2026, 12, 22, 7, 0)
        let later = at(2026, 12, 22, 7, 5)
        let started = PreparationLogic.times(startedAt: nil, goalAt: nil, progress: ProgressSummary(done: 1, total: 3), now: first)
        #expect(started.startedAt == first)
        #expect(started.goalAt == nil)
        // 2 こ済みから 1 こに戻した
        let undone = PreparationLogic.times(startedAt: first, goalAt: nil, progress: ProgressSummary(done: 1, total: 3), now: later)
        #expect(undone.startedAt == first)
    }

    @Test func 戻して済みが0こになったら始めた時刻も消える() {
        let first = at(2026, 12, 22, 7, 0)
        let later = at(2026, 12, 22, 7, 5)
        let undone = PreparationLogic.times(startedAt: first, goalAt: nil, progress: ProgressSummary(done: 0, total: 3), now: later)
        #expect(undone.startedAt == nil)
        #expect(undone.goalAt == nil)
    }

    @Test func やることが1つの子がゴールを戻したら_始めた時刻もゴールの時刻も消える() {
        let start = at(2026, 12, 22, 7, 0)
        let undone = PreparationLogic.times(startedAt: start, goalAt: start, progress: ProgressSummary(done: 0, total: 1), now: at(2026, 12, 22, 7, 1))
        #expect(undone.startedAt == nil)
        #expect(undone.goalAt == nil)
    }

    @Test func 全部済んだらゴールの時刻が付き_戻すと消える() {
        let start = at(2026, 12, 22, 7, 0)
        let goal = at(2026, 12, 22, 7, 30)
        let done = PreparationLogic.times(startedAt: start, goalAt: nil, progress: ProgressSummary(done: 3, total: 3), now: goal)
        #expect(done.goalAt == goal)
        let undone = PreparationLogic.times(startedAt: start, goalAt: goal, progress: ProgressSummary(done: 2, total: 3), now: at(2026, 12, 22, 7, 31))
        #expect(undone.goalAt == nil)
    }

    @Test func すでにゴールしていれば最初のゴールの時刻を残す() {
        let start = at(2026, 12, 22, 7, 0)
        let goal = at(2026, 12, 22, 7, 30)
        let again = PreparationLogic.times(startedAt: start, goalAt: goal, progress: ProgressSummary(done: 3, total: 3), now: at(2026, 12, 22, 7, 40))
        #expect(again.goalAt == goal)
    }
}

// MARK: - ViewModel（SwiftData はメモリの中だけ）

@MainActor
struct PreparationViewModelTests {
    private struct Fixture {
        let container: ModelContainer
        let child: Child
        let taskIDs: [UUID]
    }

    private func makeFixture() throws -> Fixture {
        let container = try ModelContainer(
            for: Child.self, ChoreTask.self, DayRecord.self, Household.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let child = Child(name: "はると", colorName: "blue", sortOrder: 0, startMinuteOfDay: 410, preparationMinutes: 40)
        context.insert(child)
        var ids: [UUID] = []
        for (index, name) in ["かおを あらう", "ふくを きがえる", "はみがき"].enumerated() {
            let task = ChoreTask(name: name, sortOrder: index)
            context.insert(task)
            child.tasks.append(task)
            ids.append(task.id)
        }
        try context.save()
        return Fixture(container: container, child: child, taskIDs: ids)
    }

    private func viewModel(_ fixture: Fixture, now: Date) -> PreparationViewModel {
        PreparationViewModel(
            child: fixture.child,
            context: fixture.container.mainContext,
            clock: FixedRaceClock(now: now),
            calendar: tokyo
        )
    }

    @Test func 押すと済みになり_あとの数が減る() throws {
        let fixture = try makeFixture()
        let vm = viewModel(fixture, now: at(2026, 12, 22, 7, 0))
        #expect(vm.headline == "あと 3 こ")

        vm.toggle(fixture.taskIDs[0])

        #expect(vm.headline == "あと 2 こ")
        #expect(vm.rows.map(\.isDone) == [true, false, false])
        #expect(vm.todayRecord?.startedAt == at(2026, 12, 22, 7, 0))
    }

    @Test func 押し間違いはもう一度押すと戻る() throws {
        let fixture = try makeFixture()
        let vm = viewModel(fixture, now: at(2026, 12, 22, 7, 0))

        vm.toggle(fixture.taskIDs[1])
        vm.toggle(fixture.taskIDs[1])

        #expect(vm.headline == "あと 3 こ")
        #expect(vm.rows.allSatisfy { !$0.isDone })
    }

    @Test func さわって戻しただけなら_次に押した時刻が始めた時刻になる() throws {
        let fixture = try makeFixture()
        let early = viewModel(fixture, now: at(2026, 12, 22, 6, 20))
        early.toggle(fixture.taskIDs[0])
        early.toggle(fixture.taskIDs[0])
        #expect(early.todayRecord?.startedAt == nil)

        viewModel(fixture, now: at(2026, 12, 22, 6, 50)).toggle(fixture.taskIDs[0])
        let last = viewModel(fixture, now: at(2026, 12, 22, 7, 15))
        last.toggle(fixture.taskIDs[1])
        last.toggle(fixture.taskIDs[2])

        #expect(last.todayRecord?.startedAt == at(2026, 12, 22, 6, 50))
        #expect(last.todayRecord?.goalAt == at(2026, 12, 22, 7, 15))
        #expect(fixture.child.records.count == 1)
    }

    @Test func 全部済むとぜんぶできたになり_ゴールの時刻が付く() throws {
        let fixture = try makeFixture()
        let vm = viewModel(fixture, now: at(2026, 12, 22, 7, 25))

        fixture.taskIDs.forEach { vm.toggle($0) }

        #expect(vm.isComplete)
        #expect(vm.headline == "ぜんぶ できた！")
        #expect(vm.todayRecord?.goalAt == at(2026, 12, 22, 7, 25))
    }

    @Test func 同じ日に開き直しても済みが残る() throws {
        let fixture = try makeFixture()
        viewModel(fixture, now: at(2026, 12, 22, 7, 0)).toggle(fixture.taskIDs[0])

        let reopened = viewModel(fixture, now: at(2026, 12, 22, 7, 10))

        #expect(reopened.rows.map(\.isDone) == [true, false, false])
        #expect(fixture.child.records.count == 1)
    }

    @Test func 次の日は前の日の済みが出ず_記録は別の日になる() throws {
        let fixture = try makeFixture()
        viewModel(fixture, now: at(2026, 12, 31, 7, 0)).toggle(fixture.taskIDs[0])

        let nextDay = viewModel(fixture, now: at(2027, 1, 1, 7, 0))
        #expect(nextDay.headline == "あと 3 こ")

        nextDay.toggle(fixture.taskIDs[2])
        #expect(nextDay.rows.map(\.isDone) == [false, false, true])
        #expect(fixture.child.records.count == 2)
    }
}
