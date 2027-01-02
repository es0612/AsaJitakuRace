import CoreGraphics

/// コースの横の並び: 左からスタート・やることの丸・旗。View の外で計算してテストする
struct RaceTrackLayout: Equatable, Sendable {
    let width: CGFloat
    /// やることの数
    let total: Int
    /// iPad は大きくする
    var scale: CGFloat = 1

    var faceSize: CGFloat { 40 * scale }
    var lineHeight: CGFloat { 8 * scale }
    var height: CGFloat { 72 * scale }
    /// 線のまん中の高さ
    var lineY: CGFloat { 62 * scale }

    var startX: CGFloat { 36 * scale }
    /// 最後の丸。旗のすぐ左
    var goalX: CGFloat { max(width - 80 * scale, startX) }
    /// 旗の棒の左はし。ゴールした子と重ならない
    var flagX: CGFloat { goalX + 30 * scale }

    /// 丸と丸の間
    var spacing: CGFloat { total > 0 ? (goalX - startX) / CGFloat(total) : 0 }
    /// 数が多いときは、くっつかないように小さくする
    var nodeSize: CGFloat { min(16 * scale, spacing * 0.7) }

    /// 済んだ数（目安は小数）の位置。0 はスタート、`total` は最後の丸
    func x(step: Double) -> CGFloat {
        startX + spacing * CGFloat(min(max(step, 0), Double(total)))
    }
}

/// 空の太陽の位置。いちばん早い子の始める時刻に左、家を出る時刻に右へ着く
enum MorningSun {
    static func progress(nowMinuteOfDay: Int, startMinutesOfDay: [Int], departureMinuteOfDay: Int?) -> Double {
        guard let start = startMinutesOfDay.min(), let departureMinuteOfDay, departureMinuteOfDay > start else { return 0.5 }
        let ratio = Double(nowMinuteOfDay - start) / Double(departureMinuteOfDay - start)
        return min(max(ratio, 0), 1)
    }
}
