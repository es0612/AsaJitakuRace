import SwiftUI

/// 太陽の通り道。太陽は今の時刻で、右へ着くと家を出る時刻
struct MorningSky: View {
    /// 0 = いちばん早い子の始める時刻、1 = 家を出る時刻
    let progress: Double
    /// 太陽の中に出す今の時刻
    let clockText: String
    var scale: CGFloat = 1
    /// 背の低い画面では、弧を低くして、下のコースを広く見せる
    var isLow = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var height: CGFloat { (isLow ? 70 : 96) * scale }
    private var peak: CGFloat { (isLow ? 36 : 58) * scale }
    private var sunSize: CGFloat { 58 * scale }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let ratio = 0.13 + 0.74 * progress
            ZStack(alignment: .topLeading) {
                Cloud()
                    .fill(.white)
                    .frame(width: 58 * scale, height: 34 * scale)
                    .position(x: width * 0.56, y: 18 * scale)

                Path { path in
                    path.move(to: CGPoint(x: 0, y: height))
                    path.addQuadCurve(
                        to: CGPoint(x: width, y: height),
                        control: CGPoint(x: width / 2, y: height - peak * 2)
                    )
                }
                .stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 3 * scale, lineCap: .round, dash: [2 * scale, 9 * scale]))

                Circle()
                    .fill(AppPalette.sun.color)
                    .overlay {
                        Text(clockText)
                            .font(.system(size: 18 * scale, weight: .black, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(AppPalette.ink.color)
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                            .padding(.horizontal, 4 * scale)
                    }
                    .frame(width: sunSize, height: sunSize)
                    .position(x: width * ratio, y: height - 4 * peak * ratio * (1 - ratio))
                    .animation(reduceMotion ? nil : .linear(duration: 0.6), value: progress)
            }
        }
        .frame(height: height)
        .clipped()
        .accessibilityHidden(true)
    }
}

private struct Cloud: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        func circle(_ x: CGFloat, _ y: CGFloat, _ diameter: CGFloat) {
            let size = rect.width * diameter
            path.addEllipse(in: CGRect(
                x: rect.minX + rect.width * x - size / 2, y: rect.minY + rect.height * y - size / 2, width: size, height: size
            ))
        }
        circle(0.5, 0.45, 0.5)
        circle(0.22, 0.68, 0.36)
        circle(0.78, 0.66, 0.38)
        path.addRoundedRect(
            in: CGRect(x: rect.minX + rect.width * 0.06, y: rect.minY + rect.height * 0.62, width: rect.width * 0.88, height: rect.height * 0.36),
            cornerSize: CGSize(width: rect.height * 0.18, height: rect.height * 0.18)
        )
        return path
    }
}
