import Foundation
import SwiftData
import Testing
@testable import AsaJitakuRace

private let tokyo: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
}()

private func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    tokyo.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
}

// MARK: - 1 行の表示

struct RaceLaneTests {
    /// 6:50 から・目安 25 分・5 こ。7:00 なら「予定ならここまで」は 2 こ
    private func lane(
        name: String = "はると",
        done: Int,
        total: Int = 5,
        start: Int = 410,
        preparation: Int = 25,
        startedAt: Date? = at(2026, 12, 23, 6, 50),
        now: Date = at(2026, 12, 23, 7, 0)
    ) -> RaceLane {
        RaceLane(
            name: name,
            colorName: "blue",
            startMinuteOfDay: start,
            preparationMinutes: preparation,
            startedAt: startedAt,
            progress: ProgressSummary(done: done, total: total),
            now: now
        )
    }

    @Test func はやい_予定どおり_おくれを自分のペースで出す() {
        #expect(lane(done: 3).paceText == "はやい")
        #expect(lane(done: 2).paceText == "よていどおり")
        #expect(lane(done: 1).paceText == "おくれ")
    }

    @Test func 残りの数と頭文字を出す() {
        let row = lane(done: 3)
        #expect(row.remainingText == "あと 2 こ")
        #expect(row.initial == "は")
    }

    @Test func まだ始めていない子は始める時刻を出し_目印は出さない() {
        let row = lane(done: 0, startedAt: nil)
        #expect(row.paceText == "6:50 から")
        #expect(row.expectedFraction == nil)
        #expect(row.accessibilityLabel == "はると、5 こ中 0 こ、6:50 から")
    }

    @Test func ゴールした子は目印を出さない() {
        let row = lane(done: 5)
        #expect(row.paceText == "ゴール")
        #expect(row.remainingText == "ぜんぶ できた！")
        #expect(row.expectedFraction == nil)
    }

    @Test func やることが無い子は目印も残りの数も出さない() {
        let row = lane(done: 0, total: 0)
        #expect(row.expectedFraction == nil)
        #expect(row.remainingText.isEmpty)
    }

    @Test func 目印は時間とともに進み_目安を過ぎたら右端で止まる() {
        #expect(lane(done: 0, now: at(2026, 12, 23, 6, 50)).expectedFraction == 0)
        #expect(lane(done: 0, now: at(2026, 12, 23, 7, 0)).expectedFraction == 0.4)
        #expect(lane(done: 0, now: at(2026, 12, 23, 7, 40)).expectedFraction == 1)
    }

    @Test func 始めた時刻と目安が違う子の目印は_それぞれの予定で動く() {
        let now = at(2026, 12, 23, 7, 10)
        // 6:50 から目安 40 分 → 半分、7:05 から目安 20 分 → 4 分の 1
        let older = lane(done: 2, total: 4, preparation: 40, startedAt: at(2026, 12, 23, 6, 50), now: now)
        let younger = lane(done: 2, total: 4, start: 425, preparation: 20, startedAt: at(2026, 12, 23, 7, 5), now: now)
        #expect(older.expectedFraction == 0.5)
        #expect(younger.expectedFraction == 0.25)
        #expect(older.pace == .onPace)
        #expect(younger.pace == .ahead)
    }

    @Test func 読み上げは名前と数と自分のペース() {
        #expect(lane(done: 3).accessibilityLabel == "はると、5 こ中 3 こ、予定より はやい")
        #expect(lane(done: 2).accessibilityLabel == "はると、5 こ中 2 こ、予定どおり")
        #expect(lane(done: 1).accessibilityLabel == "はると、5 こ中 1 こ、予定より おくれ")
        #expect(lane(done: 5).accessibilityLabel == "はると、5 こ中 5 こ、ゴール")
    }
}

// MARK: - 上に出す時刻

struct RaceBoardTextTests {
    @Test func 分は2けたで出す() {
        #expect(RaceBoardText.time(minuteOfDay: 410) == "6:50")
        #expect(RaceBoardText.time(minuteOfDay: 425) == "7:05")
        #expect(RaceBoardText.time(minuteOfDay: 0) == "0:00")
        #expect(RaceBoardText.clock(now: at(2026, 12, 23, 7, 12, 40), calendar: tokyo) == "7:12")
    }

    @Test func 出発までの残りを出し_時刻になったらじかんですに変わる() {
        func text(_ now: Date) -> String {
            RaceBoardText.departure(departureMinuteOfDay: 455, now: now, calendar: tokyo)
        }
        #expect(text(at(2026, 12, 23, 7, 12)) == "のこり 23 分")
        #expect(text(at(2026, 12, 23, 7, 34, 59)) == "のこり 1 分")
        #expect(text(at(2026, 12, 23, 7, 35)) == "じかんです")
        #expect(text(at(2026, 12, 23, 7, 50)) == "じかんです")
    }
}

// MARK: - 保存した子どもから 1 行を作る

@MainActor
struct RaceLaneFromChildTests {
    @Test func 当日の記録だけを使い_日付が変わると前の日の済みは出ない() throws {
        let container = try ModelContainer(
            for: Child.self, ChoreTask.self, DayRecord.self, Household.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        let child = Child(name: "ゆい", colorName: "orange", sortOrder: 0, startMinuteOfDay: 420, preparationMinutes: 20)
        context.insert(child)
        let tasks = (0 ..< 4).map { ChoreTask(name: "やること\($0)", sortOrder: $0) }
        for task in tasks {
            context.insert(task)
            child.tasks.append(task)
        }
        let record = DayRecord(
            day: tokyo.startOfDay(for: at(2026, 12, 31, 7, 0)),
            startedAt: at(2026, 12, 31, 7, 0),
            doneTaskIDs: [tasks[0].id]
        )
        context.insert(record)
        child.records.append(record)
        try context.save()

        let today = RaceLane(child: child, now: at(2026, 12, 31, 7, 10), calendar: tokyo)
        #expect(today.progress == ProgressSummary(done: 1, total: 4))
        #expect(today.expectedFraction == 0.5)
        #expect(today.pace == .behind)
        #expect(today.colorName == "orange")

        let nextDay = RaceLane(child: child, now: at(2027, 1, 1, 7, 10), calendar: tokyo)
        #expect(nextDay.progress == ProgressSummary(done: 0, total: 4))
        #expect(nextDay.pace == .notStarted)
        #expect(nextDay.paceText == "7:00 から")
    }
}
