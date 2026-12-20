import Foundation

/// 今の時刻を外から渡すための入口。テストでは 7:12 などに固定した時計を渡す。
protocol RaceClock: Sendable {
    var now: Date { get }
}

/// 本物の時計
struct SystemRaceClock: RaceClock {
    var now: Date { Date() }
}

/// 決まった時刻を返す時計（テスト・プレビュー用）
struct FixedRaceClock: RaceClock {
    let now: Date
}
