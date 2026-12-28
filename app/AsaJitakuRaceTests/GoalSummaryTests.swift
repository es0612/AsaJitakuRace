import Foundation
import SwiftData
import Testing
@testable import AsaJitakuRace

private let tokyo: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
}()

private func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
    tokyo.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
}

// MARK: - 表示の文（SwiftData なし）

struct GoalTextTests {
    private func summary(minutes: Int? = 22, difference: Int? = nil, goals: Int = 4) -> GoalSummary {
        GoalSummary(childName: "はると", todayMinutes: minutes, differenceFromPrevious: difference, goalsThisWeek: goals)
    }

    @Test func かかった時間を出す() {
        #expect(summary(minutes: 22).elapsedText == "22 ふん")
        #expect(summary(minutes: 30).elapsedText == "30 ぷん")
        #expect(summary(minutes: 0).elapsedText == "1 ぷん いない")
        #expect(summary(minutes: nil).elapsedText == nil)
    }

    @Test func 分の読みは数字で変わる() {
        let readings = (1 ... 10).map { GoalSummary.minutesText($0) }
        #expect(readings == [
            "1 ぷん", "2 ふん", "3 ぷん", "4 ぷん", "5 ふん",
            "6 ぷん", "7 ふん", "8 ぷん", "9 ふん", "10 ぷん",
        ])
    }

    @Test func きのうより早ければ_はやいと出す() {
        #expect(summary(difference: -2).comparisonText == "きのうより 2 ふん はやい")
        #expect(summary(difference: -1).comparisonText == "きのうより 1 ぷん はやい")
    }

    @Test func 同じときと少しおそいときは_だいたいおなじ() {
        #expect(summary(difference: 0).comparisonText == "きのうと だいたい おなじ")
        #expect(summary(difference: 2).comparisonText == "きのうと だいたい おなじ")
    }

    @Test func おそかった日は_ゆっくりと言う() {
        #expect(summary(difference: 3).comparisonText == "きのうより 3 ぷん ゆっくり")
        #expect(summary(difference: 15).comparisonText == "きのうより 15 ふん ゆっくり")
    }

    @Test func 比べた日がきのうでなければ_まえに走った日と言う() {
        func text(_ difference: Int) -> String {
            GoalSummary(
                childName: "はると", todayMinutes: 22, differenceFromPrevious: difference, goalsThisWeek: 1, isPreviousYesterday: false
            ).comparisonText
        }
        #expect(text(-2) == "まえに はしった日より 2 ふん はやい")
        #expect(text(1) == "まえに はしった日と だいたい おなじ")
        #expect(text(4) == "まえに はしった日より 4 ぷん ゆっくり")
    }

    @Test func 比べる日が無ければ_差の代わりにあしたの一言を出す() {
        #expect(summary(difference: nil).comparisonText == "あしたは きょうの じぶんと くらべよう")
    }

    @Test func 今週の回数は目安の5回と並べ_超えたら分母も増やす() {
        #expect(summary(goals: 4).weekText == "こんしゅうの ゴール 4 回 / 5 回")
        #expect(summary(goals: 6).weekText == "こんしゅうの ゴール 6 回 / 6 回")
    }

    @Test func 読み上げは名前と時間と差をまとめて読む() {
        #expect(summary(minutes: 22, difference: -2).accessibilityLabel == "はると、ゴール！ かかった じかん 22 ふん。きのうより 2 ふん はやい")
        #expect(summary(minutes: nil).accessibilityLabel == "はると、ゴール！ あしたは きょうの じぶんと くらべよう")
    }
}

// MARK: - 今週のゴール回数

struct GoalsThisWeekTests {
    private func count(_ days: [Date], now: Date) -> Int {
        RaceCalculator.goalsThisWeek(goalDays: days, now: now, calendar: tokyo)
    }

    @Test func 月曜から日曜までを数え_前の週は数えない() {
        // 2026-12-21 は月曜、12-20 は日曜
        let days = [at(2026, 12, 20), at(2026, 12, 21), at(2026, 12, 23), at(2026, 12, 27)]
        #expect(count(days, now: at(2026, 12, 21, 7, 30)) == 3)
        #expect(count(days, now: at(2026, 12, 27, 23, 59)) == 3)
        #expect(count(days, now: at(2026, 12, 20, 7, 30)) == 1)
        #expect(count(days, now: at(2026, 12, 28, 0, 0)) == 0)
    }

    @Test func 年末年始をまたぐ週も1つの週として数える() {
        // 2026-12-28（月）から 2027-01-03（日）
        let days = [at(2026, 12, 28), at(2026, 12, 31), at(2027, 1, 1)]
        #expect(count(days, now: at(2027, 1, 1, 7, 30)) == 3)
    }

    @Test func 同じ日は1回と数える() {
        #expect(count([at(2026, 12, 22), at(2026, 12, 22, 7, 30)], now: at(2026, 12, 23, 7, 0)) == 1)
    }
}

// MARK: - 記録から作る（SwiftData はメモリの中だけ）

@MainActor
struct GoalSummaryFromRecordsTests {
    private func makeContainer() throws -> ModelContainer {
        try ModelContainer(
            for: Child.self, ChoreTask.self, DayRecord.self, Household.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
    }

    private func makeChild(in context: ModelContext, runs: [(day: Date, startedAt: Date, goalAt: Date?)]) throws -> Child {
        let child = Child(name: "はると", colorName: "blue", sortOrder: 0, startMinuteOfDay: 410, preparationMinutes: 25)
        context.insert(child)
        for run in runs {
            let record = DayRecord(day: run.day, startedAt: run.startedAt, goalAt: run.goalAt)
            context.insert(record)
            child.records.append(record)
        }
        try context.save()
        return child
    }

    @Test func 元日のゴールは_大みそかの自分と_かかった時間で比べる() throws {
        let container = try makeContainer()
        // 始める時刻が違っても、比べるのはかかった時間（24 分 → 22 分）
        let child = try makeChild(in: container.mainContext, runs: [
            (day: at(2026, 12, 31), startedAt: at(2026, 12, 31, 6, 50), goalAt: at(2026, 12, 31, 7, 14)),
            (day: at(2027, 1, 1), startedAt: at(2027, 1, 1, 7, 10), goalAt: at(2027, 1, 1, 7, 32)),
        ])

        let summary = GoalSummary(child: child, now: at(2027, 1, 1, 7, 32), calendar: tokyo)

        #expect(summary == GoalSummary(childName: "はると", todayMinutes: 22, differenceFromPrevious: -2, goalsThisWeek: 2))
    }

    @Test func 月曜のゴールは_土日を飛ばして金曜の自分と比べる() throws {
        let container = try makeContainer()
        // 2026-12-25 は金曜、12-28 は月曜
        let child = try makeChild(in: container.mainContext, runs: [
            (day: at(2026, 12, 25), startedAt: at(2026, 12, 25, 6, 50), goalAt: at(2026, 12, 25, 7, 20)),
            (day: at(2026, 12, 28), startedAt: at(2026, 12, 28, 6, 50), goalAt: at(2026, 12, 28, 7, 15)),
        ])

        let summary = GoalSummary(child: child, now: at(2026, 12, 28, 7, 15), calendar: tokyo)

        #expect(summary.comparisonText == "まえに はしった日より 5 ふん はやい")
        #expect(summary.goalsThisWeek == 1)
    }

    @Test func ゴールしていない日は飛ばして_その前にゴールした日と比べる() throws {
        let container = try makeContainer()
        let child = try makeChild(in: container.mainContext, runs: [
            (day: at(2026, 12, 21), startedAt: at(2026, 12, 21, 6, 50), goalAt: at(2026, 12, 21, 7, 14)),
            (day: at(2026, 12, 22), startedAt: at(2026, 12, 22, 6, 50), goalAt: nil),
            (day: at(2026, 12, 23), startedAt: at(2026, 12, 23, 6, 50), goalAt: at(2026, 12, 23, 7, 20)),
        ])

        let summary = GoalSummary(child: child, now: at(2026, 12, 23, 7, 20), calendar: tokyo)

        #expect(summary.comparisonText == "まえに はしった日より 6 ぷん ゆっくり")
    }

    @Test func ほかにゴールした日が無ければ比べず_始めただけの日は回数にも入れない() throws {
        let container = try makeContainer()
        let child = try makeChild(in: container.mainContext, runs: [
            (day: at(2026, 12, 22), startedAt: at(2026, 12, 22, 6, 50), goalAt: nil),
            (day: at(2026, 12, 23), startedAt: at(2026, 12, 23, 6, 50), goalAt: at(2026, 12, 23, 7, 20)),
        ])

        let summary = GoalSummary(child: child, now: at(2026, 12, 23, 7, 20), calendar: tokyo)

        #expect(summary.todayMinutes == 30)
        #expect(summary.differenceFromPrevious == nil)
        #expect(summary.goalsThisWeek == 1)
    }

    @Test func じゅんびで全部済ませた直後の記録から_ゴールの中身が作れる() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let child = try makeChild(in: context, runs: [])
        let task = ChoreTask(name: "はみがき", sortOrder: 0)
        context.insert(task)
        child.tasks.append(task)
        let now = at(2026, 12, 23, 7, 0)
        let viewModel = PreparationViewModel(child: child, context: context, clock: FixedRaceClock(now: now), calendar: tokyo)

        viewModel.toggle(task.id)

        #expect(viewModel.isComplete)
        let summary = GoalSummary(child: child, now: now, calendar: tokyo)
        #expect(summary.elapsedText == "1 ぷん いない")
        #expect(summary.goalsThisWeek == 1)
    }
}
