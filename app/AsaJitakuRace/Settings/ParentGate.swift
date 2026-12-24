import Foundation

/// 設定に入る前に出す足し算。小さい子がさわって設定を変えてしまうのを防ぐ
struct ParentGate: Equatable, Sendable {
    let left: Int
    let right: Int

    var question: String { "\(left) + \(right) は？" }

    /// 答えが合っているか。全角の数字と前後の空白も受け付ける
    func accepts(_ input: String) -> Bool {
        let cleaned = input.precomposedStringWithCompatibilityMapping.trimmingCharacters(in: .whitespacesAndNewlines)
        return Int(cleaned) == left + right
    }

    /// くり上がりのある 2 けたの足し算
    static func random(using generator: inout some RandomNumberGenerator) -> ParentGate {
        ParentGate(left: Int.random(in: 14...19, using: &generator), right: Int.random(in: 6...9, using: &generator))
    }

    static func random() -> ParentGate {
        var generator = SystemRandomNumberGenerator()
        return random(using: &generator)
    }
}

/// 設定への入り方
enum ParentEntry: String, Identifiable, Sendable {
    /// 足し算に答えてから
    case gate
    /// そのまま（まだ子どもがいない初回）
    case settings

    var id: String { rawValue }

    static func initial(childCount: Int) -> ParentEntry {
        childCount == 0 ? .settings : .gate
    }
}
