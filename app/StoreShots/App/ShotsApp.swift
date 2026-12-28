import SwiftData
import SwiftUI

/// ストア用の画像を撮るときだけ使う入口（`app/screenshots.yml`）。配信するアプリには入らない。
/// 画面は本物の `RaceBoardView` で、時計を 7:12 に止め、見本の 3 人をメモリの中だけに入れる。
@main
struct ShotsApp: App {
    private let container: ModelContainer
    private let clock: FixedRaceClock

    init() {
        let calendar = Calendar.current
        // 2026-12-24 は木曜
        guard let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: 7, minute: 12)) else {
            fatalError("時刻を作れない")
        }
        clock = FixedRaceClock(now: now)
        do {
            container = try ModelContainer(
                for: Child.self, ChoreTask.self, DayRecord.self, Household.self,
                configurations: ModelConfiguration(isStoredInMemoryOnly: true)
            )
            try ShotsSample.insert(into: container.mainContext, now: now, calendar: calendar)
        } catch {
            fatalError("見本を入れられない: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RaceBoardView(clock: clock)
        }
        .modelContainer(container)
    }
}

/// 見本の 3 人（名前は架空）: はやい・よていどおり・まだ
@MainActor
private enum ShotsSample {
    static let taskNames = ["かおを あらう", "ふくを きがえる", "あさごはん", "はみがき", "ランドセル"]

    static func insert(into context: ModelContext, now: Date, calendar: Calendar) throws {
        context.insert(Household(departureMinuteOfDay: 7 * 60 + 35))
        let haruto = add("はると", color: .blue, order: 0, start: 6 * 60 + 50, preparation: 40, to: context)
        let yui = add("ゆい", color: .orange, order: 1, start: 6 * 60 + 55, preparation: 25, to: context)
        _ = add("そうた", color: .green, order: 2, start: 7 * 60 + 15, preparation: 20, to: context)

        // はるとは月曜からきのうまで毎朝ゴールしている。きのうは 24 分かかった
        for daysAgo in 1...3 {
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: now) else { continue }
            let started = RaceCalculator.date(minuteOfDay: haruto.startMinuteOfDay, sameDayAs: day, calendar: calendar)
            record(haruto, done: taskNames.count, startedAt: started, goalAt: started.addingTimeInterval(24 * 60), calendar: calendar, in: context)
        }
        // けさは、はるとが 4 こ、ゆいが 3 こ済んでいる
        for (child, done) in [(haruto, 4), (yui, 3)] {
            let started = RaceCalculator.date(minuteOfDay: child.startMinuteOfDay, sameDayAs: now, calendar: calendar)
            record(child, done: done, startedAt: started, goalAt: nil, calendar: calendar, in: context)
        }
        try context.save()
    }

    private static func add(
        _ name: String, color: ChildColor, order: Int, start: Int, preparation: Int, to context: ModelContext
    ) -> Child {
        let child = Child(
            name: name, colorName: color.rawValue, sortOrder: order, startMinuteOfDay: start, preparationMinutes: preparation
        )
        context.insert(child)
        for (index, taskName) in taskNames.enumerated() {
            let task = ChoreTask(name: taskName, sortOrder: index)
            context.insert(task)
            child.tasks.append(task)
        }
        return child
    }

    private static func record(
        _ child: Child, done: Int, startedAt: Date, goalAt: Date?, calendar: Calendar, in context: ModelContext
    ) {
        let ids = child.tasks.sorted { $0.sortOrder < $1.sortOrder }.prefix(done).map(\.id)
        let record = DayRecord(
            day: calendar.startOfDay(for: startedAt), startedAt: startedAt, doneTaskIDs: Array(ids), goalAt: goalAt
        )
        context.insert(record)
        child.records.append(record)
    }
}
