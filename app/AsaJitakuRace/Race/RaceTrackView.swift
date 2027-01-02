import SwiftUI

/// 1 人分のコース: 線・やることの丸・旗・走る子。点線の丸は「予定ならここまで」
struct RaceTrackView: View {
    let lane: RaceLane
    var scale: CGFloat = 1
    /// 横向きの iPhone の、左右の余白の幅。道の線だけを、ここまで伸ばして画面の端に届かせる
    var sideInset: CGFloat = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var color: Color { AppPalette.child(named: lane.colorName).color }
    private var done: Int { lane.progress.done }

    var body: some View {
        GeometryReader { proxy in
            track(RaceTrackLayout(width: proxy.size.width, total: lane.progress.total, scale: scale))
        }
        .frame(height: RaceTrackLayout(width: 0, total: 0, scale: scale).height)
        .accessibilityHidden(true)
    }

    private func track(_ layout: RaceTrackLayout) -> some View {
        let faceY = layout.lineY - layout.faceSize * RunnerView.footDistance
        return ZStack(alignment: .topLeading) {
            line(AppPalette.track.color, width: layout.width + sideInset, layout: layout)
            line(color, width: layout.x(step: Double(done)), layout: layout)

            ForEach(0..<lane.progress.total, id: \.self) { index in
                let isDone = index < done
                Circle()
                    .fill(isDone ? color : AppPalette.card.color)
                    .overlay(Circle().strokeBorder(isDone ? color : AppPalette.node.color, lineWidth: 2 * scale))
                    .frame(width: layout.nodeSize, height: layout.nodeSize)
                    .position(x: layout.x(step: Double(index + 1)), y: layout.lineY)
            }

            flag
                .offset(x: layout.flagX, y: 4 * scale)

            if let expected = lane.expectedFraction {
                Circle()
                    .strokeBorder(
                        AppPalette.ink.color,
                        style: StrokeStyle(lineWidth: 2.5 * scale, dash: [4 * scale, 4 * scale])
                    )
                    .frame(width: layout.faceSize, height: layout.faceSize)
                    .position(x: layout.x(step: expected * Double(lane.progress.total)), y: faceY)
                    // 「視差効果を減らす」のときは動かさず、すぐ次の場所に出す
                    .animation(reduceMotion ? nil : .linear(duration: 0.4), value: expected)
            }

            RunnerView(initial: lane.initial, color: color, size: layout.faceSize, step: done)
                .modifier(Hop(step: done, height: reduceMotion ? 0 : layout.faceSize * 0.35))
                .position(x: layout.x(step: Double(done)), y: faceY)
        }
        .animation(reduceMotion ? nil : .spring(duration: 0.5, bounce: 0.25), value: done)
    }

    private func line(_ color: Color, width: CGFloat, layout: RaceTrackLayout) -> some View {
        Rectangle()
            .fill(color)
            .frame(width: width + sideInset, height: layout.lineHeight)
            .offset(x: -sideInset, y: layout.lineY - layout.lineHeight / 2)
    }

    private var flag: some View {
        HStack(alignment: .top, spacing: 0) {
            Capsule()
                .fill(AppPalette.ink.color)
                .frame(width: 4 * scale, height: 60 * scale)
            Checkers(columns: 4, rows: 3)
                .fill(AppPalette.ink.color)
                .background(.white)
                .frame(width: 28 * scale, height: 21 * scale)
                .padding(.top, 4 * scale)
        }
    }
}

/// 1 つ済むたびに、ぴょんと跳ねる
private struct Hop: ViewModifier {
    let step: Int
    let height: CGFloat

    func body(content: Content) -> some View {
        let height = height
        content.keyframeAnimator(initialValue: CGFloat.zero, trigger: step) { view, offset in
            view.offset(y: offset)
        } keyframes: { _ in
            KeyframeTrack(\.self) {
                CubicKeyframe(-height, duration: 0.2)
                SpringKeyframe(CGFloat.zero, duration: 0.35)
            }
        }
    }
}
