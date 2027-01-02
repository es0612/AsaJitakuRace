import Foundation
import Observation
import SwiftData

/// じゅんび画面の ViewModel。済みはその日の `DayRecord` に持つので、アプリを閉じてもその日のうちは残り、日付が変わると前の日の済みは出ない。
@MainActor
@Observable
final class PreparationViewModel {
    let child: Child
    private let context: ModelContext
    private let clock: any RaceClock
    private let calendar: Calendar

    /// 表示を作り直すための今日の記録（無ければ nil）
    private(set) var todayRecord: DayRecord?

    init(child: Child, context: ModelContext, clock: any RaceClock = SystemRaceClock(), calendar: Calendar = .current) {
        self.child = child
        self.context = context
        self.clock = clock
        self.calendar = calendar
        self.todayRecord = RaceCalculator.record(on: clock.now, in: child.records, calendar: calendar)
    }

    var title: String { PreparationLogic.title(childName: child.name) }

    var rows: [PreparationRow] {
        PreparationLogic.rows(
            tasks: child.tasks.map { (id: $0.id, name: $0.name, sortOrder: $0.sortOrder) },
            doneTaskIDs: todayRecord?.doneTaskIDs ?? []
        )
    }

    var progress: ProgressSummary {
        RaceCalculator.progress(taskIDs: child.tasks.map(\.id), doneTaskIDs: todayRecord?.doneTaskIDs ?? [])
    }

    /// 上のコースに出すもの。済みは `todayRecord` から読むので、押すとすぐ進む
    var lane: RaceLane {
        RaceLane(
            name: child.name,
            colorName: child.colorName,
            startMinuteOfDay: child.startMinuteOfDay,
            preparationMinutes: child.preparationMinutes,
            startedAt: todayRecord?.startedAt,
            progress: progress,
            now: clock.now
        )
    }

    var headline: String { PreparationLogic.headline(for: progress) }

    var isComplete: Bool { progress.isComplete }

    /// 日付が変わったときなどに、今日の記録を選び直す
    func refresh() {
        todayRecord = RaceCalculator.record(on: clock.now, in: child.records, calendar: calendar)
    }

    /// 1 行を済み／戻す。今日の記録が無ければ作る
    func toggle(_ taskID: UUID) {
        let now = clock.now
        let record = recordForToday(now: now)
        record.doneTaskIDs = PreparationLogic.toggled(taskID, in: record.doneTaskIDs)
        let summary = RaceCalculator.progress(taskIDs: child.tasks.map(\.id), doneTaskIDs: record.doneTaskIDs)
        let times = PreparationLogic.times(
            startedAt: record.startedAt,
            goalAt: record.goalAt,
            progress: summary,
            now: now
        )
        record.startedAt = times.startedAt
        record.goalAt = times.goalAt
        try? context.save()
        todayRecord = record
    }

    private func recordForToday(now: Date) -> DayRecord {
        if let existing = RaceCalculator.record(on: now, in: child.records, calendar: calendar) {
            return existing
        }
        let record = DayRecord(day: calendar.startOfDay(for: now))
        context.insert(record)
        // 逆向きの関係（record.child）も SwiftData が合わせる
        child.records.append(record)
        return record
    }
}
