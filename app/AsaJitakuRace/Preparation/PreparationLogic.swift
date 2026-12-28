import Foundation

/// じゅんび画面の 1 行（やること 1 つと、済んだかどうか）
struct PreparationRow: Identifiable, Equatable, Sendable {
    let id: UUID
    let name: String
    let isDone: Bool

    /// VoiceOver の読み上げ。状態まで読む（例「かおを あらう、済み」）
    var accessibilityLabel: String {
        "\(name)、\(isDone ? "済み" : "まだ")"
    }
}

/// じゅんび画面の表示と「済み／戻す」の計算。SwiftData と時計を使わずにテストできるようにしている。
enum PreparationLogic {
    /// 見出し（例「はるとの じゅんび」）
    static func title(childName: String) -> String {
        "\(childName)の じゅんび"
    }

    /// 大きく出す一言。全部済んだら「ぜんぶ できた！」、そうでなければ「あと N こ」
    static func headline(for progress: ProgressSummary) -> String {
        progress.isComplete ? "ぜんぶ できた！" : "あと \(progress.remaining) こ"
    }

    /// 済んだなら戻す、まだなら済みにする（押し間違いを戻せる）。並びは済ませた順のまま
    static func toggled(_ taskID: UUID, in doneTaskIDs: [UUID]) -> [UUID] {
        if doneTaskIDs.contains(taskID) {
            return doneTaskIDs.filter { $0 != taskID }
        }
        return doneTaskIDs + [taskID]
    }

    /// やることの一覧（並び順どおり）と済んだ ID から、画面の行を作る
    static func rows(tasks: [(id: UUID, name: String, sortOrder: Int)], doneTaskIDs: [UUID]) -> [PreparationRow] {
        let done = Set(doneTaskIDs)
        return tasks
            .sorted { $0.sortOrder < $1.sortOrder }
            .map { PreparationRow(id: $0.id, name: $0.name, isDone: done.contains($0.id)) }
    }

    /// 済み／戻すのあとの、始めた時刻とゴールの時刻。
    /// - 始めた時刻: まだ無ければ、はじめて押した時刻にする。1 つでも済みが残っていれば、戻しても消さない。
    ///   済みが 0 こに戻ったら消して「まだ始めていない」にする（さわっただけの朝に、かかった時間がずれないように。#14）
    /// - ゴール: 全部済んだ時刻。済みを戻して全部でなくなったら消す。すでにゴールしていれば最初の時刻を残す
    static func times(
        startedAt: Date?,
        goalAt: Date?,
        progress: ProgressSummary,
        now: Date
    ) -> (startedAt: Date?, goalAt: Date?) {
        guard progress.done > 0 else { return (nil, nil) }
        let started = startedAt ?? now
        guard progress.isComplete else { return (started, nil) }
        return (started, goalAt ?? now)
    }
}
