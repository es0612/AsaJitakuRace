import Foundation
import SwiftData

/// レースに出る子ども 1 人。始める時刻と準備の目安の時間は子どもごとに違う（Shinya 判断 2026-12-19）。
@Model
final class Child {
    var name: String
    /// 棒の色の名前（例 "orange"）。見た目は画面の側で決める
    var colorName: String
    /// 並び順（小さいほど上）
    var sortOrder: Int
    /// 始める時刻。0 時からの分（6:50 なら 410）
    var startMinuteOfDay: Int
    /// 準備にかかる目安の時間（分）
    var preparationMinutes: Int

    @Relationship(deleteRule: .cascade, inverse: \ChoreTask.child)
    var tasks: [ChoreTask] = []

    @Relationship(deleteRule: .cascade, inverse: \DayRecord.child)
    var records: [DayRecord] = []

    init(name: String, colorName: String, sortOrder: Int, startMinuteOfDay: Int, preparationMinutes: Int) {
        self.name = name
        self.colorName = colorName
        self.sortOrder = sortOrder
        self.startMinuteOfDay = startMinuteOfDay
        self.preparationMinutes = preparationMinutes
    }
}
