import Foundation
import SwiftData
import Testing
@testable import AsaJitakuRace

private let tokyo: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
}()

private func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int) -> Date {
    tokyo.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

/// 途中で時刻を進められる時計。テストの中（メインアクター）だけで使う
private final class MovableClock: RaceClock, @unchecked Sendable {
    var now: Date

    init(now: Date) {
        self.now = now
    }
}

/// 画面の移り変わり（SwiftData はメモリの中だけ）
@MainActor
struct RaceFlowTests {
    private let container: ModelContainer
    private let clock = MovableClock(now: at(2026, 12, 31, 7, 0))
    private let haruto: Child
    private let yui: Child

    init() throws {
        container = try ModelContainer(
            for: Child.self, ChoreTask.self, DayRecord.self, Household.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        haruto = Child(name: "はると", colorName: "blue", sortOrder: 0, startMinuteOfDay: 410, preparationMinutes: 40)
        yui = Child(name: "ゆい", colorName: "orange", sortOrder: 1, startMinuteOfDay: 420, preparationMinutes: 25)
        for child in [haruto, yui] {
            context.insert(child)
            for (index, name) in ["かおを あらう", "はみがき"].enumerated() {
                let task = ChoreTask(name: name, sortOrder: index)
                context.insert(task)
                child.tasks.append(task)
            }
        }
        // 保存すると ID が決まる（保存の前と後で persistentModelID は変わる）
        try context.save()
    }

    private func makeFlow() -> RaceFlow {
        RaceFlow(clock: clock, calendar: tokyo)
    }

    /// その子のやることを、7:00 に 1 つ・7:22 に残りと済ませる
    private func finishAllTasks(of child: Child) {
        let viewModel = PreparationViewModel(
            child: child, context: container.mainContext, clock: clock, calendar: tokyo
        )
        let ids = viewModel.rows.map(\.id)
        viewModel.toggle(ids[0])
        clock.now = at(2026, 12, 31, 7, 22)
        viewModel.toggle(ids[1])
    }

    @Test func 起動したときはレースから始まる() {
        #expect(makeFlow().path.isEmpty)
    }

    @Test func 子どもを押すとその子のじゅんびが開く() {
        let flow = makeFlow()
        flow.openPreparation(of: yui)
        #expect(flow.path == [.preparation(yui.persistentModelID)])
    }

    @Test func 全部済むとゴールへ進み_もどるとレースになる() {
        let flow = makeFlow()
        flow.openPreparation(of: haruto)
        finishAllTasks(of: haruto)

        flow.finishPreparation(of: haruto)

        let summary = GoalSummary(childName: "はると", todayMinutes: 22, differenceFromYesterday: nil, goalsThisWeek: 1)
        #expect(flow.path == [.preparation(haruto.persistentModelID), .goal(summary)])

        flow.backToRace()
        #expect(flow.path.isEmpty)
    }

    @Test func ゴールは二重に重ならず_開いていない子では進まない() {
        let flow = makeFlow()
        flow.finishPreparation(of: haruto)
        #expect(flow.path.isEmpty)

        flow.openPreparation(of: haruto)
        flow.finishPreparation(of: yui)
        #expect(flow.path == [.preparation(haruto.persistentModelID)])

        flow.finishPreparation(of: haruto)
        flow.finishPreparation(of: haruto)
        #expect(flow.path.count == 2)
    }

    @Test func 同じ日に戻ってきたら開いていた画面のまま() {
        let flow = makeFlow()
        flow.openPreparation(of: haruto)
        clock.now = at(2026, 12, 31, 23, 59)
        flow.returnToApp()
        #expect(flow.path == [.preparation(haruto.persistentModelID)])
    }

    @Test func 日付が変わってから戻ると_レースに戻り前の日の済みは残らない() {
        let flow = makeFlow()
        flow.openPreparation(of: haruto)
        finishAllTasks(of: haruto)
        flow.finishPreparation(of: haruto)
        #expect(RaceLane(child: haruto, now: clock.now, calendar: tokyo).progress.done == 2)

        clock.now = at(2027, 1, 1, 6, 50)
        flow.returnToApp()

        #expect(flow.path.isEmpty)
        let lane = RaceLane(child: haruto, now: clock.now, calendar: tokyo)
        #expect(lane.progress.done == 0)
        #expect(lane.pace == .notStarted)
    }

    @Test func つけたまま日をまたいでも_今日開いたじゅんびは閉じない() {
        let flow = makeFlow()
        clock.now = at(2027, 1, 1, 6, 50)
        flow.openPreparation(of: haruto)
        flow.returnToApp()
        #expect(flow.path == [.preparation(haruto.persistentModelID)])
    }

    @Test func 次の日に起動し直しても前の日の済みは残らない() {
        finishAllTasks(of: haruto)
        clock.now = at(2027, 1, 1, 6, 50)

        #expect(makeFlow().path.isEmpty)
        #expect(RaceLane(child: haruto, now: clock.now, calendar: tokyo).progress.done == 0)
    }
}
