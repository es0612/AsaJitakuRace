import SwiftUI

/// 数字だけを大きくした文（例「あと **3** こ」「**23** ぷん」）。読み上げは元の文のまま
struct BigNumberText: View {
    let text: String
    let numberSize: CGFloat
    let wordSize: CGFloat

    var body: some View {
        Self.parts(of: text)
            .reduce(Text(verbatim: "")) { joined, part in
                joined + Text(verbatim: part.text)
                    .font(.system(size: part.isNumber ? numberSize : wordSize, weight: .black, design: .rounded))
            }
            .monospacedDigit()
            .fixedSize(horizontal: false, vertical: true)
    }

    struct Part: Equatable {
        let text: String
        let isNumber: Bool
    }

    /// 数字の続きと、それ以外に分ける
    nonisolated static func parts(of text: String) -> [Part] {
        var parts: [Part] = []
        for character in text {
            let isNumber = character.isNumber
            if let last = parts.last, last.isNumber == isNumber {
                parts[parts.count - 1] = Part(text: last.text + String(character), isNumber: isNumber)
            } else {
                parts.append(Part(text: String(character), isNumber: isNumber))
            }
        }
        return parts
    }
}

/// 市松もようの黒います。旗とゴールの帯に使う（白い地は呼ぶ側が敷く）
struct Checkers: Shape {
    let columns: Int
    let rows: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        guard columns > 0, rows > 0 else { return path }
        let width = rect.width / CGFloat(columns)
        let height = rect.height / CGFloat(rows)
        for row in 0..<rows {
            for column in 0..<columns where (row + column).isMultiple(of: 2) {
                path.addRect(CGRect(
                    x: rect.minX + CGFloat(column) * width,
                    y: rect.minY + CGFloat(row) * height,
                    width: width,
                    height: height
                ))
            }
        }
        return path
    }
}

/// 大きい主役のボタン
struct BigButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(.title2, design: .rounded, weight: .heavy))
            .foregroundStyle(AppPalette.ink.color)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 20)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 64)
            .background(AppPalette.sky.color, in: RoundedRectangle(cornerRadius: 32))
            .contentShape(RoundedRectangle(cornerRadius: 32))
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}

/// コースや行を押したときに、少しだけ暗くする
struct PressDimStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.06 : 0)
    }
}
