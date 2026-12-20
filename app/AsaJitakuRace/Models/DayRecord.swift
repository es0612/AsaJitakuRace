import Foundation
import SwiftData

/// 子ども 1 人の、1 日分の記録。「済み」は日ごとの記録に持つので、日付が変わると前日の済みは残らない。
@Model
final class DayRecord {
    /// その日の 0 時（`Calendar.startOfDay(for:)`）
    var day: Date
    /// 実際に始めた時刻。まだ始めていなければ nil
    var startedAt: Date?
    /// 済んだやること（`ChoreTask.id`）
    var doneTaskIDs: [UUID]
    /// ゴールした時刻。まだなら nil
    var goalAt: Date?
    var child: Child?

    init(day: Date, startedAt: Date? = nil, doneTaskIDs: [UUID] = [], goalAt: Date? = nil, child: Child? = nil) {
        self.day = day
        self.startedAt = startedAt
        self.doneTaskIDs = doneTaskIDs
        self.goalAt = goalAt
        self.child = child
    }
}

extension DayRecord: DayRecording {}
