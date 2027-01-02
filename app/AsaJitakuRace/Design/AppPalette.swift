import SwiftUI

/// 色 1 つ分。見やすさの比をテストで確かめられるように、数で持つ
struct Tone: Equatable, Sendable {
    let hex: UInt32

    init(_ hex: UInt32) { self.hex = hex }

    var color: Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// アプリの色はここだけで決める。元はアイコン（青い空・赤い太陽・走る子）。
/// 朝の空の画面なので、端末が暗い表示でも明るいまま出す（`RaceBoardView` で固定）
enum AppPalette {
    /// 空（レースの地）
    static let sky = Tone(0x3BA5FF)
    /// 空の中の、まだ始めていない子のコースと丸いボタン
    static let skyLight = Tone(0x8CCAFF)
    /// いちばん下の地面
    static let ground = Tone(0x1C6BC0)
    static let onGround = Tone(0xFFFFFF)
    /// じゅんびの一覧の地
    static let page = Tone(0xEAF5FF)
    /// 走っている子のコースと、札
    static let card = Tone(0xFFFFFF)
    /// ゴールした子のコース
    static let goalLane = Tone(0xFFF1B8)

    static let ink = Tone(0x10233A)
    /// 補助の文字
    static let inkSoft = Tone(0x47607A)

    /// 太陽と、ゴールの地
    static let sun = Tone(0xFF5A33)
    /// ゴールの文字の影
    static let sunShade = Tone(0xB93212)
    /// こんしゅうの印と、紙ふぶき
    static let gold = Tone(0xFFD23A)

    /// まだ走っていないコースの線
    static let track = Tone(0xD5EAFB)
    /// まだ済んでいない丸のふち
    static let node = Tone(0x6590B8)

    /// 子どもの色。`Child.colorName` を渡す。知らない名前なら青
    static func child(named name: String) -> Tone {
        switch name {
        case "orange": Tone(0xF2501F)
        case "green": Tone(0x258F4B)
        default: Tone(0x1D74D8)
        }
    }
}
