import Foundation

/// ゴール画面に出すもの。SwiftData と時計を使わずにテストできるようにしている。
/// きょうだいの順位は持たない。比べる相手は自分だけ（Shinya 判断 2026-12-19）。
/// きのう走っていなければ、7 日以内で最後にゴールした日の自分と比べる（#18、Shinya 判断 2026-12-28）。
struct GoalSummary: Hashable, Sendable {
    let childName: String
    /// きょうのかかった時間（分）。記録が無ければ nil
    let todayMinutes: Int?
    /// 前にゴールした日の自分との差（分）。マイナスなら前より早い。比べられなければ nil
    let differenceFromPrevious: Int?
    /// 今週（月曜始まり）ゴールした日の数
    let goalsThisWeek: Int
    /// 比べた日がきのうか。false なら、それより前の日（一言の「きのう」を言い換える）
    var isPreviousYesterday = true
    /// 走る子の色（`Child.colorName`）
    var colorName = "blue"

    /// 今週の目安の回数（学校・園のある月曜から金曜の 5 日）
    static let weeklyTarget = 5
    /// 前よりおそくても、この分数までは「だいたい おなじ」と言う
    static let aboutSameMinutes = 2

    /// 大きく出す一言
    static let headline = "ゴール！"

    /// かかった時間（例「22 ふん」）。1 分に満たなければ「1 ぷん いない」
    var elapsedText: String? {
        guard let todayMinutes else { return nil }
        return todayMinutes > 0 ? Self.minutesText(todayMinutes) : "1 ぷん いない"
    }

    /// 前の自分との差（例「きのうより 2 ふん はやい」「まえに はしった日より 2 ふん はやい」）。おそかった日も責めない言い方にする
    var comparisonText: String {
        guard let difference = differenceFromPrevious else {
            return "あしたは きょうの じぶんと くらべよう"
        }
        let previous = isPreviousYesterday ? "きのう" : "まえに はしった日"
        if difference < 0 { return "\(previous)より \(Self.minutesText(-difference)) はやい" }
        if difference <= Self.aboutSameMinutes { return "\(previous)と だいたい おなじ" }
        return "\(previous)より \(Self.minutesText(difference)) ゆっくり"
    }

    /// 丸の中に出す頭文字
    var initial: String { String(childName.prefix(1)) }

    /// 比べた日のかかった時間（分）。比べられなければ nil
    var previousMinutes: Int? {
        guard let todayMinutes, let differenceFromPrevious else { return nil }
        return todayMinutes - differenceFromPrevious
    }

    /// 比べる棒の、前の日の名前
    var previousLabel: String { isPreviousYesterday ? "きのう" : "まえ" }

    /// 比べる棒の長さ（0〜1）。長いほうを 1 にする。比べられなければ nil
    var bars: (previous: Double, today: Double)? {
        guard let previousMinutes, let todayMinutes else { return nil }
        let longest = Double(max(previousMinutes, todayMinutes, 1))
        return (Double(previousMinutes) / longest, Double(todayMinutes) / longest)
    }

    /// こんしゅうの丸の数。目安の 5 こ、超えたら走った日の数
    var weekDots: Int { max(goalsThisWeek, Self.weeklyTarget) }

    /// 今週のゴール回数（例「こんしゅうの ゴール 4 回 / 5 回」）。土日も走って目安を超えたら、分母も合わせて増やす
    var weekText: String {
        "こんしゅうの ゴール \(goalsThisWeek) 回 / \(weekDots) 回"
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
        // 始めただけの日は飛ばして、その前にゴールした日と比べる
        let finished = child.records.filter { RaceCalculator.elapsedMinutes(startedAt: $0.startedAt, goalAt: $0.goalAt) != nil }
        let previous = RaceCalculator.previousRecord(now: now, in: finished, calendar: calendar)
        let todayMinutes = RaceCalculator.elapsedMinutes(startedAt: today?.startedAt, goalAt: today?.goalAt)
        self.init(
            childName: child.name,
            todayMinutes: todayMinutes,
            differenceFromPrevious: RaceCalculator.differenceFromPrevious(
                todayMinutes: todayMinutes,
                previousMinutes: RaceCalculator.elapsedMinutes(startedAt: previous?.startedAt, goalAt: previous?.goalAt)
            ),
            goalsThisWeek: RaceCalculator.goalsThisWeek(
                goalDays: child.records.filter { $0.goalAt != nil }.map(\.day),
                now: now,
                calendar: calendar
            ),
            isPreviousYesterday: previous.map { RaceCalculator.isYesterday($0.day, now: now, calendar: calendar) } ?? true,
            colorName: child.colorName
        )
    }
}
