import SwiftUI

/// 走る子: 頭文字の入った色つきの丸に、手と足。1 歩ごとに手足を入れ替える
struct RunnerView: View {
    let initial: String
    let color: Color
    /// 丸の大きさ
    let size: CGFloat
    /// 済んだ数。奇数と偶数で手足の形を変える
    var step = 0
    /// まわりの白いふち（色の地の上に置くとき）
    var hasRing = false

    var body: some View {
        ZStack {
            RunnerLimbs(isOtherStep: !step.isMultiple(of: 2))
                .stroke(
                    AppPalette.ink.color,
                    style: StrokeStyle(lineWidth: size * 0.09, lineCap: .round, lineJoin: .round)
                )
            Circle()
                .fill(color)
            if hasRing {
                Circle()
                    .strokeBorder(.white, lineWidth: size * 0.07)
            }
            Text(initial)
                .font(.system(size: size * 0.52, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    /// 丸の中心から、足の先（線の上の端）まで。`size` を掛けて使う
    static let footDistance: CGFloat = 0.66
}

/// 手と足。丸の半径を 1 とした座標で持つ
private struct RunnerLimbs: Shape {
    let isOtherStep: Bool

    private var lines: [[CGPoint]] {
        if isOtherStep {
            [
                [CGPoint(x: 0.7, y: 0.1), CGPoint(x: 1.2, y: 0.28)],
                [CGPoint(x: -0.7, y: 0.1), CGPoint(x: -1.2, y: -0.12)],
                [CGPoint(x: -0.25, y: 0.8), CGPoint(x: -0.55, y: 1.12), CGPoint(x: -0.92, y: 0.98)],
                [CGPoint(x: 0.2, y: 0.8), CGPoint(x: 0.5, y: 1.22)],
            ]
        } else {
            [
                [CGPoint(x: 0.7, y: 0.15), CGPoint(x: 1.18, y: -0.22)],
                [CGPoint(x: -0.7, y: 0.2), CGPoint(x: -1.2, y: 0.43)],
                [CGPoint(x: -0.2, y: 0.8), CGPoint(x: -0.58, y: 1.22)],
                [CGPoint(x: 0.25, y: 0.8), CGPoint(x: 0.6, y: 1.14), CGPoint(x: 0.82, y: 0.88)],
            ]
        }
    }

    func path(in rect: CGRect) -> Path {
        let radius = min(rect.width, rect.height) / 2
        var path = Path()
        for line in lines {
            path.addLines(line.map { CGPoint(x: rect.midX + $0.x * radius, y: rect.midY + $0.y * radius) })
        }
        return path
    }
}
