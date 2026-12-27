import Foundation

/// 朝の間だけ、画面を自動で消さないかを決める（#25 の案 (b)）。
/// 置いて見る使い方のため、いちばん早い子の始める 30 分前から、出発の 15 分後までは消さない。
/// 全員がゴールしたら、出発前でもふだんどおりに戻す。
enum ScreenAwake {
    /// 始める時刻の何分前から消さないか
    static let minutesBeforeStart = 30
    /// 出発の何分後まで消さないか
    static let minutesAfterDeparture = 15

    /// - Parameters:
    ///   - nowMinuteOfDay: 今の時刻（0 時からの分）
    ///   - startMinutesOfDay: 子どもごとの始める時刻
    ///   - departureMinuteOfDay: 家を出る時刻。まだ決めていなければ nil
    ///   - allFinished: やることのある子が全員ゴールしたか
    static func shouldKeepAwake(
        nowMinuteOfDay: Int,
        startMinutesOfDay: [Int],
        departureMinuteOfDay: Int?,
        allFinished: Bool
    ) -> Bool {
        guard !allFinished,
              let earliestStart = startMinutesOfDay.min(),
              let departureMinuteOfDay
        else { return false }
        let from = earliestStart - minutesBeforeStart
        let until = departureMinuteOfDay + minutesAfterDeparture
        return from <= nowMinuteOfDay && nowMinuteOfDay < until
    }

    /// やることのある子が 1 人以上いて、その全員がゴールしたか。やることのある子がいなければ false
    static func allFinished(_ lanes: [RaceLane]) -> Bool {
        let racing = lanes.filter { $0.progress.total > 0 }
        return !racing.isEmpty && racing.allSatisfy { $0.pace == .finished }
    }
}
