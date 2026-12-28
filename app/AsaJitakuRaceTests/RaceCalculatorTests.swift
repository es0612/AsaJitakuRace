import Foundation
import Testing
@testable import AsaJitakuRace

/// 日付を組み立てるための固定の暦（日本時間）
private let tokyo: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    return calendar
}()

private func at(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) -> Date {
    tokyo.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute, second: second))!
}

/// 記録を選ぶテスト用（SwiftData を使わない）
private struct StubRecord: DayRecording, Equatable {
    let day: Date
    let label: String
}

private func ids(_ count: Int) -> [UUID] {
    (0..<count).map { _ in UUID() }
}

// MARK: - 進み具合

struct ProgressTests {
    @Test func 済んだ数と全部の数から_あとNこと割合を出す() {
        let tasks = ids(5)
        let progress = RaceCalculator.progress(taskIDs: tasks, doneTaskIDs: [tasks[0], tasks[3]])
        #expect(progress == ProgressSummary(done: 2, total: 5))
        #expect(progress.remaining == 3)
        #expect(progress.fraction == 0.4)
        #expect(progress.isComplete == false)
    }

    @Test func 全部済んだら完了() {
        let tasks = ids(3)
        let progress = RaceCalculator.progress(taskIDs: tasks, doneTaskIDs: tasks)
        #expect(progress.remaining == 0)
        #expect(progress.fraction == 1)
        #expect(progress.isComplete)
    }

    @Test func やることが0件なら_割合は0で完了ではない() {
        let progress = RaceCalculator.progress(taskIDs: [], doneTaskIDs: [])
        #expect(progress == ProgressSummary(done: 0, total: 0))
        #expect(progress.remaining == 0)
        #expect(progress.fraction == 0)
        #expect(progress.isComplete == false)
    }

    @Test func 消したやることと重なった済みは数えない() {
        let tasks = ids(2)
        let deleted = UUID()
        let progress = RaceCalculator.progress(taskIDs: tasks, doneTaskIDs: [tasks[0], tasks[0], deleted])
        #expect(progress == ProgressSummary(done: 1, total: 2))
    }
}

// MARK: - 自分のペースとの差

struct PaceTests {
    // 6:50 に始めて、目安 25 分・やること 5 こ。7:00 なら「予定ならここまで」は 2 こ
    private let start = at(2026, 12, 21, 6, 50)
    private let tenMinutesLater = at(2026, 12, 21, 7, 0)

    private func pace(done: Int, total: Int = 5, startedAt: Date?, now: Date, preparation: Int = 25) -> PaceStatus {
        RaceCalculator.pace(
            startedAt: startedAt,
            now: now,
            preparationMinutes: preparation,
            progress: ProgressSummary(done: done, total: total)
        )
    }

    @Test func まだ始めていなければ_始めていない() {
        #expect(pace(done: 0, startedAt: nil, now: tenMinutesLater) == .notStarted)
        // 予定の始める時刻を過ぎていても、始めるまでは始めていない
        #expect(pace(done: 0, startedAt: nil, now: at(2026, 12, 21, 7, 30)) == .notStarted)
    }

    @Test func 予定ならここまでの数は_経過時間と目安の時間から出す() {
        let expected = RaceCalculator.expectedDone(startedAt: start, now: tenMinutesLater, preparationMinutes: 25, total: 5)
        #expect(expected == 2)
    }

    @Test func 予定と同じなら予定どおり_1こ多ければはやい_1こ少なければおくれ() {
        #expect(pace(done: 2, startedAt: start, now: tenMinutesLater) == .onPace)
        #expect(pace(done: 3, startedAt: start, now: tenMinutesLater) == .ahead)
        #expect(pace(done: 1, startedAt: start, now: tenMinutesLater) == .behind)
    }

    @Test func 目安の時間を過ぎて終わっていなければおくれ_全部済んでいればゴール() {
        let late = at(2026, 12, 21, 7, 20) // 30 分たった（目安は 25 分）
        #expect(RaceCalculator.expectedDone(startedAt: start, now: late, preparationMinutes: 25, total: 5) == 5)
        #expect(pace(done: 4, startedAt: start, now: late) == .behind)
        #expect(pace(done: 5, startedAt: start, now: late) == .finished)
    }

    @Test func やることが0件なら_始めていれば予定どおり() {
        #expect(pace(done: 0, total: 0, startedAt: start, now: tenMinutesLater) == .onPace)
        #expect(RaceCalculator.expectedDone(startedAt: start, now: tenMinutesLater, preparationMinutes: 25, total: 0) == 0)
    }

    @Test func 時計が始めた時刻より前なら_予定は0こ() {
        let before = at(2026, 12, 21, 6, 45)
        #expect(RaceCalculator.expectedDone(startedAt: start, now: before, preparationMinutes: 25, total: 5) == 0)
        #expect(pace(done: 0, startedAt: start, now: before) == .onPace)
    }

    @Test func 目安の時間が0分なら_始めた時点で全部が予定() {
        #expect(RaceCalculator.expectedDone(startedAt: start, now: start, preparationMinutes: 0, total: 4) == 4)
    }

    @Test func 始める時刻と目安が違う3人は_それぞれ自分のペースで計算される() {
        let now = at(2026, 12, 21, 7, 12)
        // 兄: 6:50 開始・目安 25 分・5 こ → 予定 4.4 こ、済み 3 こ
        let older = pace(done: 3, total: 5, startedAt: at(2026, 12, 21, 6, 50), now: now, preparation: 25)
        // 姉: 7:00 開始・目安 30 分・6 こ → 予定 2.4 こ、済み 4 こ
        let middle = pace(done: 4, total: 6, startedAt: at(2026, 12, 21, 7, 0), now: now, preparation: 30)
        // 弟: 7:10 開始・目安 20 分・4 こ → 予定 0.4 こ、済み 0 こ
        let younger = pace(done: 0, total: 4, startedAt: at(2026, 12, 21, 7, 10), now: now, preparation: 20)
        #expect(older == .behind)
        #expect(middle == .ahead)
        #expect(younger == .onPace)
    }
}

// MARK: - 出発までの残り

struct DepartureTests {
    private let departure = 7 * 60 + 35 // 7:35

    private func remaining(_ now: Date) -> Int {
        RaceCalculator.minutesUntilDeparture(departureMinuteOfDay: departure, now: now, calendar: tokyo)
    }

    @Test func 出発までの残り分を出す() {
        #expect(remaining(at(2026, 12, 21, 7, 12)) == 23)
    }

    @Test func 端数は切り上げる() {
        #expect(remaining(at(2026, 12, 21, 7, 12, 30)) == 23)
        #expect(remaining(at(2026, 12, 21, 7, 34, 59)) == 1)
    }

    @Test func 出発時刻を過ぎたら0() {
        #expect(remaining(at(2026, 12, 21, 7, 35)) == 0)
        #expect(remaining(at(2026, 12, 21, 7, 40)) == 0)
        #expect(remaining(at(2026, 12, 21, 23, 50)) == 0)
    }

    @Test func 日付をまたいだら_その日の出発時刻までを数える() {
        #expect(remaining(at(2026, 12, 22, 0, 10)) == 7 * 60 + 25)
        // 年末から年始へ
        #expect(remaining(at(2027, 1, 1, 7, 0)) == 35)
    }

    @Test func 始める時刻をその日の日付にする() {
        let date = RaceCalculator.date(minuteOfDay: 6 * 60 + 50, sameDayAs: at(2026, 12, 31, 23, 59), calendar: tokyo)
        #expect(date == at(2026, 12, 31, 6, 50))
    }
}

// MARK: - かかった時間と、前に走った日の自分との差

struct ElapsedTests {
    @Test func かかった時間は分で四捨五入() {
        let start = at(2026, 12, 21, 6, 50)
        #expect(RaceCalculator.elapsedMinutes(startedAt: start, goalAt: at(2026, 12, 21, 7, 15, 40)) == 26)
        #expect(RaceCalculator.elapsedMinutes(startedAt: start, goalAt: at(2026, 12, 21, 7, 15, 20)) == 25)
    }

    @Test func ゴールが始めた時刻より前なら0() {
        #expect(RaceCalculator.elapsedMinutes(startedAt: at(2026, 12, 21, 7, 0), goalAt: at(2026, 12, 21, 6, 59)) == 0)
    }

    @Test func 始めていない日とゴールしていない日はかかった時間が無い() {
        #expect(RaceCalculator.elapsedMinutes(startedAt: nil, goalAt: at(2026, 12, 21, 7, 0)) == nil)
        #expect(RaceCalculator.elapsedMinutes(startedAt: at(2026, 12, 21, 7, 0), goalAt: nil) == nil)
    }

    @Test func 前に走った日の自分との差_マイナスなら前より早い() {
        #expect(RaceCalculator.differenceFromPrevious(todayMinutes: 24, previousMinutes: 26) == -2)
        #expect(RaceCalculator.differenceFromPrevious(todayMinutes: 30, previousMinutes: 26) == 4)
        #expect(RaceCalculator.differenceFromPrevious(todayMinutes: 26, previousMinutes: 26) == 0)
    }

    @Test func 前の記録が無ければ差は無い() {
        #expect(RaceCalculator.differenceFromPrevious(todayMinutes: 24, previousMinutes: nil) == nil)
        #expect(RaceCalculator.differenceFromPrevious(todayMinutes: nil, previousMinutes: 26) == nil)
    }
}

// MARK: - その日の記録（日付が変わったら前日の済みが残らない）

struct DayRecordSelectionTests {
    private let dec20 = StubRecord(day: tokyo.startOfDay(for: at(2026, 12, 20, 12, 0)), label: "12/20")
    private let dec21 = StubRecord(day: tokyo.startOfDay(for: at(2026, 12, 21, 12, 0)), label: "12/21")

    @Test func きょうの記録ときのうの記録を選ぶ() {
        let now = at(2026, 12, 21, 7, 0)
        #expect(RaceCalculator.record(on: now, in: [dec20, dec21], calendar: tokyo) == dec21)
        #expect(RaceCalculator.previousRecord(now: now, in: [dec20, dec21], calendar: tokyo) == dec20)
    }

    @Test func 日付が変わると_きょうの記録は無く_前日はきのうになる() {
        let afterMidnight = at(2026, 12, 22, 0, 5)
        #expect(RaceCalculator.record(on: afterMidnight, in: [dec20, dec21], calendar: tokyo) == nil)
        #expect(RaceCalculator.previousRecord(now: afterMidnight, in: [dec20, dec21], calendar: tokyo) == dec21)
    }

    @Test func きのうの記録が無ければ_いちばん新しい前の日を選ぶ() {
        let now = at(2026, 12, 23, 7, 0)
        #expect(RaceCalculator.previousRecord(now: now, in: [dec21, dec20], calendar: tokyo) == dec21)
        #expect(!RaceCalculator.isYesterday(dec21.day, now: now, calendar: tokyo))
        #expect(RaceCalculator.isYesterday(dec21.day, now: at(2026, 12, 22, 0, 5), calendar: tokyo))
    }

    @Test func さかのぼるのは7日前まで_きょうの記録とは比べない() {
        #expect(RaceCalculator.previousRecord(now: at(2026, 12, 27, 23, 59), in: [dec20], calendar: tokyo) == dec20)
        #expect(RaceCalculator.previousRecord(now: at(2026, 12, 28, 0, 0), in: [dec20], calendar: tokyo) == nil)
        #expect(RaceCalculator.previousRecord(now: at(2026, 12, 20, 7, 0), in: [dec20], calendar: tokyo) == nil)
    }

    @Test func 月末と年末をまたいでも前の日がきのう() {
        let nov30 = StubRecord(day: tokyo.startOfDay(for: at(2026, 11, 30, 12, 0)), label: "11/30")
        let dec31 = StubRecord(day: tokyo.startOfDay(for: at(2026, 12, 31, 12, 0)), label: "12/31")
        #expect(RaceCalculator.previousRecord(now: at(2026, 12, 1, 7, 0), in: [nov30, dec31], calendar: tokyo) == nov30)
        #expect(RaceCalculator.previousRecord(now: at(2027, 1, 1, 7, 0), in: [nov30, dec31], calendar: tokyo) == dec31)
    }

    @Test func 前日の済みはきょうの進み具合に残らず_前日のかかった時間は比較に使える() {
        let task = ChoreTask(name: "はみがき", sortOrder: 0)
        let yesterday = DayRecord(
            day: tokyo.startOfDay(for: at(2026, 12, 21, 12, 0)),
            startedAt: at(2026, 12, 21, 6, 50),
            doneTaskIDs: [task.id],
            goalAt: at(2026, 12, 21, 7, 16)
        )
        let now = at(2026, 12, 22, 7, 0)

        let today = RaceCalculator.record(on: now, in: [yesterday], calendar: tokyo)
        #expect(today == nil)
        let progress = RaceCalculator.progress(taskIDs: [task.id], doneTaskIDs: today?.doneTaskIDs ?? [])
        #expect(progress.done == 0)

        let previous = RaceCalculator.previousRecord(now: now, in: [yesterday], calendar: tokyo)
        let previousMinutes = RaceCalculator.elapsedMinutes(startedAt: previous?.startedAt, goalAt: previous?.goalAt)
        #expect(previousMinutes == 26)
    }
}

// MARK: - 子どもの数と時計

struct RosterAndClockTests {
    @Test func 子どもは3人まで足せる() {
        #expect(ChildRoster.maxChildren == 3)
        #expect(ChildRoster.canAdd(currentCount: 0))
        #expect(ChildRoster.canAdd(currentCount: 2))
        #expect(ChildRoster.canAdd(currentCount: 3) == false)
    }

    @Test func 固定した時計は決めた時刻を返す() {
        let clock: any RaceClock = FixedRaceClock(now: at(2026, 12, 21, 7, 12))
        #expect(clock.now == at(2026, 12, 21, 7, 12))
    }

    @Test func 子どもは始める時刻と目安の時間を持つ() {
        let child = Child(name: "たろう", colorName: "orange", sortOrder: 0, startMinuteOfDay: 6 * 60 + 50, preparationMinutes: 25)
        #expect(child.startMinuteOfDay == 410)
        #expect(child.preparationMinutes == 25)
    }
}
