import SwiftUI

/// ゴールの紙ふぶき。開いたときに 1 回だけ上から落ちて、そのまま残る
struct Confetti: View {
    private struct Piece {
        let x: CGFloat
        let y: CGFloat
        let angle: Double
        let tone: Tone
        let delay: Double
    }

    private static let pieces: [Piece] = [
        Piece(x: 0.07, y: 0.24, angle: -8, tone: AppPalette.gold, delay: 0.05),
        Piece(x: 0.17, y: 0.40, angle: 24, tone: AppPalette.child(named: "blue"), delay: 0.20),
        Piece(x: 0.06, y: 0.62, angle: 40, tone: AppPalette.card, delay: 0.10),
        Piece(x: 0.13, y: 0.86, angle: -35, tone: AppPalette.gold, delay: 0.28),
        Piece(x: 0.30, y: 0.08, angle: 62, tone: AppPalette.card, delay: 0.00),
        Piece(x: 0.33, y: 0.52, angle: 15, tone: AppPalette.sky, delay: 0.24),
        Piece(x: 0.64, y: 0.10, angle: 20, tone: AppPalette.gold, delay: 0.12),
        Piece(x: 0.70, y: 0.50, angle: -50, tone: AppPalette.card, delay: 0.30),
        Piece(x: 0.84, y: 0.30, angle: 12, tone: AppPalette.sky, delay: 0.06),
        Piece(x: 0.93, y: 0.16, angle: -4, tone: AppPalette.card, delay: 0.18),
        Piece(x: 0.94, y: 0.56, angle: 8, tone: AppPalette.gold, delay: 0.22),
        Piece(x: 0.85, y: 0.82, angle: 34, tone: AppPalette.child(named: "blue"), delay: 0.14),
    ]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasFallen = false

    var body: some View {
        GeometryReader { proxy in
            ForEach(Self.pieces.indices, id: \.self) { index in
                let piece = Self.pieces[index]
                let isDown = hasFallen || reduceMotion
                RoundedRectangle(cornerRadius: 2)
                    .fill(piece.tone.color)
                    .frame(width: 10, height: 16)
                    .rotationEffect(.degrees(isDown ? piece.angle : piece.angle - 220))
                    .position(
                        x: proxy.size.width * piece.x,
                        y: isDown ? proxy.size.height * piece.y : -40
                    )
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.9).delay(piece.delay), value: hasFallen)
            }
        }
        .onAppear { hasFallen = true }
        .accessibilityHidden(true)
    }
}
