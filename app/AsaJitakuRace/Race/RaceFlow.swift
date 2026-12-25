import Foundation
import Observation
import SwiftData

/// レースの上に重ねる画面
enum RaceRoute: Hashable {
    /// じゅんび（子どもの ID）
    case preparation(PersistentIdentifier)
    case goal(GoalSummary)
}

/// 画面の移り変わり: きょうのレース → じゅんび → ゴール → レース。
/// どこへ進むか・いつレースに戻すかをここで決め、View は `path` をそのまま映す。
@MainActor
@Observable
final class RaceFlow {
    /// レースの上に重なっている画面。空ならレース
    var path: [RaceRoute] = []

    private let clock: any RaceClock
    private let calendar: Calendar
    /// 重ねた画面を開いた日の 0 時
    private var openedDay: Date

    init(clock: any RaceClock = SystemRaceClock(), calendar: Calendar = .current) {
        self.clock = clock
        self.calendar = calendar
        self.openedDay = calendar.startOfDay(for: clock.now)
    }

    /// レースで子どもを押した
    func openPreparation(of child: Child) {
        openedDay = calendar.startOfDay(for: clock.now)
        path = [.preparation(child.persistentModelID)]
    }

    /// じゅんびが全部済んだ。その子のじゅんびを開いているときだけゴールへ進む（二重に重ねない）
    func finishPreparation(of child: Child) {
        guard path.last == .preparation(child.persistentModelID) else { return }
        path.append(.goal(GoalSummary(child: child, now: clock.now, calendar: calendar)))
    }

    func backToRace() {
        path = []
    }

    /// アプリの画面に戻ってきた。日付が変わっていたら、前の日のじゅんび・ゴールを閉じてレースから始める
    func returnToApp() {
        guard !calendar.isDate(openedDay, inSameDayAs: clock.now) else { return }
        openedDay = calendar.startOfDay(for: clock.now)
        path = []
    }
}
