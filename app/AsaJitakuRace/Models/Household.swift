import Foundation
import SwiftData

/// 家の設定。家の出発時刻を持つ（1 件だけ作る）。
@Model
final class Household {
    /// 家の出発時刻。0 時からの分（7:35 なら 455）
    var departureMinuteOfDay: Int

    init(departureMinuteOfDay: Int) {
        self.departureMinuteOfDay = departureMinuteOfDay
    }
}

/// 子どもの登録の上限
enum ChildRoster {
    /// 登録できる子どもの数（Shinya の家が 3 人。課金の線は後で決める）
    static let maxChildren = 3

    /// 今 `currentCount` 人いるときに、もう 1 人足せるか
    static func canAdd(currentCount: Int) -> Bool {
        currentCount < maxChildren
    }
}
