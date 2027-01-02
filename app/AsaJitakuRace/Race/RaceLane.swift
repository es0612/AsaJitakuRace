import Foundation

/// きょうのレース画面の 1 行（子ども 1 人）に出すもの。SwiftData と時計を使わずにテストできるようにしている。
/// きょうだいの順位は持たない。比べるのは、それぞれの「自分のペース」だけ。
struct RaceLane: Equatable, Sendable {
    let name: String
    let colorName: String
    let startMinuteOfDay: Int
    let progress: ProgressSummary
    let pace: PaceStatus
    /// 「予定ならここまで」の目印の位置（0〜1）。まだ始めていない・ゴールした・やることが無いときは出さない（nil）
    let expectedFraction: Double?

    init(
        name: String,
        colorName: String,
        startMinuteOfDay: Int,
        preparationMinutes: Int,
        startedAt: Date?,
        progress: ProgressSummary,
        now: Date
    ) {
        self.name = name
        self.colorName = colorName
        self.startMinuteOfDay = startMinuteOfDay
        self.progress = progress
        let pace = RaceCalculator.pace(
            startedAt: startedAt,
            now: now,
            preparationMinutes: preparationMinutes,
            progress: progress
        )
        self.pace = pace
        if let startedAt, pace != .finished, progress.total > 0 {
            // 目印とはやい／おくれの言葉がずれないよう、pace と同じ計算（実際に始めた時刻から）を使う
            let expected = RaceCalculator.expectedDone(
                startedAt: startedAt,
                now: now,
                preparationMinutes: preparationMinutes,
                total: progress.total
            )
            expectedFraction = expected / Double(progress.total)
        } else {
            expectedFraction = nil
        }
    }

    /// 丸の中に出す頭文字
    var initial: String { String(name.prefix(1)) }

    /// 「あと N こ」。ゴールしたら「ぜんぶ できた！」、やることが無ければ空
    var remainingText: String {
        progress.total > 0 ? PreparationLogic.headline(for: progress) : ""
    }

    /// 自分のペースに対してどうか。まだなら始める時刻（例「6:50 から」）
    var paceText: String {
        switch pace {
        case .notStarted: "\(RaceBoardText.time(minuteOfDay: startMinuteOfDay)) から"
        case .ahead: "はやい"
        case .onPace: "よていどおり"
        case .behind: "おくれ"
        case .finished: "ゴール"
        }
    }

    /// VoiceOver の読み上げ（例「はると、5 こ中 3 こ、予定より はやい」）
    var accessibilityLabel: String {
        let paceReading = switch pace {
        case .notStarted: "\(RaceBoardText.time(minuteOfDay: startMinuteOfDay)) から"
        case .ahead: "予定より はやい"
        case .onPace: "予定どおり"
        case .behind: "予定より おくれ"
        case .finished: "ゴール"
        }
        return "\(name)、\(progress.total) こ中 \(progress.done) こ、\(paceReading)"
    }
}

extension RaceLane {
    /// 子どもと、その日の記録から 1 行を作る。日付が変わると前の日の済みは出ない
    init(child: Child, now: Date, calendar: Calendar) {
        let record = RaceCalculator.record(on: now, in: child.records, calendar: calendar)
        self.init(
            name: child.name,
            colorName: child.colorName,
            startMinuteOfDay: child.startMinuteOfDay,
            preparationMinutes: child.preparationMinutes,
            startedAt: record?.startedAt,
            progress: RaceCalculator.progress(taskIDs: child.tasks.map(\.id), doneTaskIDs: record?.doneTaskIDs ?? []),
            now: now
        )
    }
}

/// きょうのレース画面の上に出す時刻の文
enum RaceBoardText {
    /// 0 時からの分を「6:50」の形にする
    static func time(minuteOfDay: Int) -> String {
        let minute = minuteOfDay % 60
        return "\(minuteOfDay / 60):\(minute < 10 ? "0" : "")\(minute)"
    }

    /// 今の時刻（例「7:12」）
    static func clock(now: Date, calendar: Calendar) -> String {
        time(minuteOfDay: calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now))
    }

    /// 出発までの残り（例「のこり 23 分」）。出発時刻になったら「じかんです」
    static func departure(departureMinuteOfDay: Int, now: Date, calendar: Calendar) -> String {
        let minutes = RaceCalculator.minutesUntilDeparture(
            departureMinuteOfDay: departureMinuteOfDay,
            now: now,
            calendar: calendar
        )
        return minutes > 0 ? "のこり \(minutes) 分" : "じかんです"
    }

    /// 大きく出す残り（例「23 ぷん」）。出発時刻になったら「じかんです」
    static func minutesLeft(departureMinuteOfDay: Int, now: Date, calendar: Calendar) -> String {
        let minutes = RaceCalculator.minutesUntilDeparture(
            departureMinuteOfDay: departureMinuteOfDay,
            now: now,
            calendar: calendar
        )
        return minutes > 0 ? GoalSummary.minutesText(minutes) : "じかんです"
    }

    /// 上の空の読み上げ（例「でかけるまで のこり 23 分、いま 7:12」）
    static func headerReading(departureMinuteOfDay: Int?, now: Date, calendar: Calendar) -> String {
        let clockReading = "いま \(clock(now: now, calendar: calendar))"
        guard let departureMinuteOfDay else { return clockReading }
        return "でかけるまで \(departure(departureMinuteOfDay: departureMinuteOfDay, now: now, calendar: calendar))、\(clockReading)"
    }
}
