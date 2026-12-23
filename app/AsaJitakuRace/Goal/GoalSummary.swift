import Foundation

/// ゴール画面に出すもの。SwiftData と時計を使わずにテストできるようにしている。
/// きょうだいの順位は持たない。比べる相手はきのうの自分だけ（Shinya 判断 2026-12-19）。
struct GoalSummary: Hashable, Sendable {
    let childName: String
    /// きょうのかかった時間（分）。記録が無ければ nil
    let todayMinutes: Int?
    /// きのうの自分との差（分）。マイナスならきのうより早い。比べられなければ nil
    let differenceFromYesterday: Int?
    /// 今週（月曜始まり）ゴールした日の数
    let goalsThisWeek: Int

    /// 今週の目安の回数（学校・園のある月曜から金曜の 5 日）
    static let weeklyTarget = 5
    /// きのうよりおそくても、この分数までは「だいたい おなじ」と言う
    static let aboutSameMinutes = 2

    /// 大きく出す一言
    static let headline = "ゴール！"

    /// かかった時間（例「22 ふん」）。1 分に満たなければ「1 ぷん いない」
    var elapsedText: String? {
        guard let todayMinutes else { return nil }
        return todayMinutes > 0 ? Self.minutesText(todayMinutes) : "1 ぷん いない"
    }

    /// きのうの自分との差（例「きのうより 2 ふん はやい」）。おそかった日も責めない言い方にする
    var comparisonText: String {
        guard let difference = differenceFromYesterday else {
            return "あしたは きょうの じぶんと くらべよう"
        }
        if difference < 0 { return "きのうより \(Self.minutesText(-difference)) はやい" }
        if difference <= Self.aboutSameMinutes { return "きのうと だいたい おなじ" }
        return "きのうより \(Self.minutesText(difference)) ゆっくり"
    }

    /// 今週のゴール回数（例「こんしゅうの ゴール 4 回 / 5 回」）。土日も走って目安を超えたら、分母も合わせて増やす
    var weekText: String {
        "こんしゅうの ゴール \(goalsThisWeek) 回 / \(max(goalsThisWeek, Self.weeklyTarget)) 回"
    }

    /// VoiceOver の読み上げ（例「はると、ゴール！ かかった じかん 22 ふん。きのうより 2 ふん はやい」）
    var accessibilityLabel: String {
        let elapsed = elapsedText.map { " かかった じかん \($0)。" } ?? " "
        return "\(childName)、\(Self.headline)\(elapsed)\(comparisonText)"
    }

    /// 分の読み。2・5・7・9 で終わるときは「ふん」、ほかは「ぷん」
    static func minutesText(_ minutes: Int) -> String {
        "\(minutes) \([2, 5, 7, 9].contains(minutes % 10) ? "ふん" : "ぷん")"
    }
}

extension GoalSummary {
    /// 子どもの記録から、`now` の日のゴールを作る。計算は `RaceCalculator`（#2）が行う
    init(child: Child, now: Date, calendar: Calendar) {
        let today = RaceCalculator.record(on: now, in: child.records, calendar: calendar)
        let yesterday = RaceCalculator.yesterdayRecord(now: now, in: child.records, calendar: calendar)
        let todayMinutes = RaceCalculator.elapsedMinutes(startedAt: today?.startedAt, goalAt: today?.goalAt)
        self.init(
            childName: child.name,
            todayMinutes: todayMinutes,
            differenceFromYesterday: RaceCalculator.differenceFromYesterday(
                todayMinutes: todayMinutes,
                yesterdayMinutes: RaceCalculator.elapsedMinutes(startedAt: yesterday?.startedAt, goalAt: yesterday?.goalAt)
            ),
            goalsThisWeek: RaceCalculator.goalsThisWeek(
                goalDays: child.records.filter { $0.goalAt != nil }.map(\.day),
                now: now,
                calendar: calendar
            )
        )
    }
}
