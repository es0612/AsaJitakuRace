import Foundation

/// 自分のペースに対して、今どうか。きょうだいとの順位は出さない（比べる相手は前に走った日の自分）。
enum PaceStatus: Equatable, Sendable {
    /// まだ始めていない
    case notStarted
    /// 予定より 1 こ以上進んでいる
    case ahead
    /// 予定どおり（差が 1 こ未満）
    case onPace
    /// 予定より 1 こ以上おくれている（目安の時間を過ぎて終わっていないときも）
    case behind
    /// 全部済んだ
    case finished
}

/// 進み具合（済んだ数 / 全部）
struct ProgressSummary: Equatable, Sendable {
    let done: Int
    let total: Int

    /// 「あと N こ」
    var remaining: Int { max(total - done, 0) }

    /// 棒の長さ（0〜1）。やることが 0 件なら 0
    var fraction: Double {
        guard total > 0 else { return 0 }
        return min(Double(done) / Double(total), 1)
    }

    /// 全部済んだか。やることが 0 件のときは false（済ませるものが無い）
    var isComplete: Bool { total > 0 && done >= total }
}

/// その日の記録として選べるもの（SwiftData を使わずにテストできるようにプロトコルにしている）
protocol DayRecording {
    /// その日の 0 時
    var day: Date { get }
}

/// 「きょうのレース」の計算。時刻はすべて引数で受け取る（`Date()` を読まない）。
enum RaceCalculator {
    // MARK: 進み具合

    /// 子どものやることの ID の一覧と、済んだ ID から進み具合を出す。
    /// 済んだ ID のうち、今のやることの一覧に無いもの（消したやること）は数えない。
    static func progress(taskIDs: [UUID], doneTaskIDs: [UUID]) -> ProgressSummary {
        let current = Set(taskIDs)
        let done = Set(doneTaskIDs).intersection(current).count
        return ProgressSummary(done: done, total: current.count)
    }

    // MARK: 自分のペースとの差

    /// 始めてからの経過時間と目安の時間から出す「予定ならここまで」の数（小数）。
    /// 目安の時間を過ぎたら全部。時計が始めた時刻より前を指していたら 0。
    static func expectedDone(startedAt: Date, now: Date, preparationMinutes: Int, total: Int) -> Double {
        guard total > 0 else { return 0 }
        guard preparationMinutes > 0 else { return Double(total) }
        let elapsed = max(now.timeIntervalSince(startedAt), 0)
        let ratio = min(elapsed / Double(preparationMinutes * 60), 1)
        return ratio * Double(total)
    }

    /// 自分のペースに対して、はやい／予定どおり／おくれ。
    /// 予定の数と実際の数の差が 1 こ以上ならはやい・おくれとする（1 こ未満の差は予定どおり）。
    static func pace(startedAt: Date?, now: Date, preparationMinutes: Int, progress: ProgressSummary) -> PaceStatus {
        guard let startedAt else { return .notStarted }
        if progress.isComplete { return .finished }
        // やることが 0 件なら比べるものが無いので、予定どおりとする
        guard progress.total > 0 else { return .onPace }
        let expected = expectedDone(
            startedAt: startedAt,
            now: now,
            preparationMinutes: preparationMinutes,
            total: progress.total
        )
        let difference = Double(progress.done) - expected
        if difference >= 1 { return .ahead }
        if difference <= -1 { return .behind }
        return .onPace
    }

    // MARK: 出発までの残り

    /// `now` と同じ日の出発時刻までの残り分（端数は切り上げ。過ぎていたら 0）。
    static func minutesUntilDeparture(departureMinuteOfDay: Int, now: Date, calendar: Calendar) -> Int {
        let departure = date(minuteOfDay: departureMinuteOfDay, sameDayAs: now, calendar: calendar)
        let seconds = departure.timeIntervalSince(now)
        guard seconds > 0 else { return 0 }
        return Int((seconds / 60).rounded(.up))
    }

    /// `day` と同じ日の、0 時から `minuteOfDay` 分の時刻（始める時刻・出発時刻を日付にする）
    static func date(minuteOfDay: Int, sameDayAs day: Date, calendar: Calendar) -> Date {
        let start = calendar.startOfDay(for: day)
        return calendar.date(byAdding: .minute, value: minuteOfDay, to: start) ?? start
    }

    // MARK: かかった時間と、前に走った日の自分との差

    /// かかった時間（分、四捨五入）。ゴールが始めた時刻より前なら 0。
    static func elapsedMinutes(startedAt: Date, goalAt: Date) -> Int {
        let seconds = max(goalAt.timeIntervalSince(startedAt), 0)
        return Int((seconds / 60).rounded())
    }

    /// 記録 1 日分のかかった時間。始めていない・ゴールしていない日は nil。
    static func elapsedMinutes(startedAt: Date?, goalAt: Date?) -> Int? {
        guard let startedAt, let goalAt else { return nil }
        return elapsedMinutes(startedAt: startedAt, goalAt: goalAt)
    }

    /// 前に走った日の自分との差（分）。マイナスなら前より早い。どちらかが無ければ nil。
    static func differenceFromPrevious(todayMinutes: Int?, previousMinutes: Int?) -> Int? {
        guard let todayMinutes, let previousMinutes else { return nil }
        return todayMinutes - previousMinutes
    }

    // MARK: 今週のゴール回数

    /// `now` を含む週（端末の「週の始まり」の設定によらず月曜始まり）に、ゴールした日の数。同じ日は 1 回と数える。
    static func goalsThisWeek(goalDays: [Date], now: Date, calendar: Calendar) -> Int {
        let today = calendar.startOfDay(for: now)
        let weekday = calendar.component(.weekday, from: today) // 1 = 日曜, 2 = 月曜
        guard let monday = calendar.date(byAdding: .day, value: -((weekday + 5) % 7), to: today),
              let nextMonday = calendar.date(byAdding: .day, value: 7, to: monday) else { return 0 }
        let days = goalDays.filter { $0 >= monday && $0 < nextMonday }.map { calendar.startOfDay(for: $0) }
        return Set(days).count
    }

    // MARK: その日の記録を選ぶ

    /// `date` と同じ日の記録。無ければ nil（その日の「済み」はまだ何も無い）。
    static func record<Record: DayRecording>(on date: Date, in records: [Record], calendar: Calendar) -> Record? {
        records.first { calendar.isDate($0.day, inSameDayAs: date) }
    }

    /// 比べる相手をさかのぼる日数。長い休みの後に、ずっと前の自分とは比べない（#18）
    static let previousRecordDays = 7

    /// `now` の日より前の 7 日以内で、いちばん新しい記録（月末・年末をまたいでも数える）。無ければ nil。
    /// 土日や休みの日を挟んでも、前に走った日と比べられるようにする（#18）
    static func previousRecord<Record: DayRecording>(now: Date, in records: [Record], calendar: Calendar) -> Record? {
        let today = calendar.startOfDay(for: now)
        guard let oldest = calendar.date(byAdding: .day, value: -previousRecordDays, to: today) else { return nil }
        return records.filter { $0.day >= oldest && $0.day < today }.max { $0.day < $1.day }
    }

    /// `day` が、`now` の前の日か
    static func isYesterday(_ day: Date, now: Date, calendar: Calendar) -> Bool {
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now)) else { return false }
        return calendar.isDate(day, inSameDayAs: yesterday)
    }
}
