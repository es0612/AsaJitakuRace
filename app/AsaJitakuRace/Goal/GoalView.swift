import SwiftUI

/// ゴール画面。走りきった子と、かかった時間・前に走った日の自分との差を見せる。
/// 出す文と棒の長さは `GoalSummary`（View の外の純粋な型）が決める。
struct GoalView: View {
    let summary: GoalSummary
    /// 「レースにもどる」を押したときに呼ぶ
    let onBackToRace: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 60
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 60
    @ScaledMetric(relativeTo: .largeTitle) private var wordSize: CGFloat = 26
    /// 棒の前の名前の幅。大きい文字でも 2 本の棒の左をそろえる
    @ScaledMetric(relativeTo: .headline) private var barLabelWidth: CGFloat = 62
    @ScaledMetric(relativeTo: .headline) private var dotSize: CGFloat = 36
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @State private var hasArrived = false

    private var isWide: Bool { horizontalSizeClass == .regular }


    init(summary: GoalSummary, onBackToRace: @escaping () -> Void) {
        self.summary = summary
        self.onBackToRace = onBackToRace
    }

    var body: some View {
        GeometryReader { proxy in
            // 背の低い画面では全体を詰めて、週の丸までを送らずに見せる
            let isCompact = proxy.size.height < 560
            ScrollView {
                VStack(spacing: 0) {
                    finishLine(isCompact: isCompact, sideInset: max(proxy.safeAreaInsets.leading, proxy.safeAreaInsets.trailing))
                    result(isCompact: isCompact)
                        .frame(maxWidth: isWide ? 680 : 560)
                        .padding(.horizontal, 20)
                        .padding(.vertical, isCompact ? 12 : 20)
                        .frame(maxWidth: .infinity)
                        .background(AppPalette.card.color)
                }
            }
        }
        // 背の低い画面や大きい文字でも、もどるボタンはいつも見える
        .safeAreaInset(edge: .bottom, spacing: 0) {
            Button("レースに もどる", action: onBackToRace)
                .buttonStyle(BigButtonStyle())
                .frame(maxWidth: isWide ? 680 : 560)
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 12)
                .frame(maxWidth: .infinity)
                .background(AppPalette.card.color)
        }
        // 引っぱったときも、上は赤、下は白に見える
        .background {
            VStack(spacing: 0) {
                AppPalette.sun.color
                AppPalette.card.color
            }
            .ignoresSafeArea()
        }
        .foregroundStyle(AppPalette.ink.color)
        .toolbarBackground(.hidden, for: .navigationBar)
        .onAppear { hasArrived = true }
        .sensoryFeedback(.success, trigger: hasArrived)
    }

    // MARK: ゴールの線

    private func finishLine(isCompact: Bool, sideInset: CGFloat) -> some View {
        let runnerSize: CGFloat = isCompact ? 92 : (isWide ? 220 : 148)
        return VStack(spacing: 0) {
            VStack(spacing: isCompact ? 8 : 18) {
                Text(GoalSummary.headline)
                    .font(.system(size: isCompact ? headlineSize * 0.8 : headlineSize, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .shadow(color: AppPalette.sunShade.color, radius: 0, y: 4)
                    .minimumScaleFactor(0.5)
                    .lineLimit(1)
                RunnerView(
                    initial: summary.initial,
                    color: AppPalette.child(named: summary.colorName).color,
                    size: runnerSize,
                    hasRing: true
                )
                .scaleEffect(hasArrived || reduceMotion ? 1 : 0.4, anchor: .bottom)
                .animation(reduceMotion ? nil : .spring(duration: 0.6, bounce: 0.45), value: hasArrived)
                // 足の先が、下の帯の上に乗る
                .padding(.bottom, runnerSize * (RunnerView.footDistance - 0.5))
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 4)
            .background { Confetti() }
            .background(AppPalette.sun.color)

            Checkers(columns: 12, rows: 2)
                .fill(AppPalette.ink.color)
                .background(.white)
                .frame(height: isCompact ? 36 : 52)
                // 横向きの iPhone でも、帯を画面の端まで届かせる
                .padding(.horizontal, -sideInset)
        }
        .accessibilityHidden(true)
    }

    // MARK: 結果

    private func result(isCompact: Bool) -> some View {
        VStack(alignment: .leading, spacing: isCompact ? 14 : 20) {
            VStack(alignment: .leading, spacing: isCompact ? 10 : 14) {
                // 大きい文字で横に収まらないときは縦に並べる
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        nameText.lineLimit(1)
                        Spacer(minLength: 0)
                        elapsed
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        nameText
                        elapsed
                    }
                }
                if let bars = summary.bars {
                    bar(summary.previousLabel, fraction: bars.previous, tone: AppPalette.track)
                    bar("きょう", fraction: bars.today, tone: AppPalette.sun)
                }
                Text(summary.comparisonText)
                    .font(.system(.title3, design: .rounded, weight: .heavy))
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(summary.accessibilityLabel)

            week
        }
    }

    private var nameText: some View {
        Text(summary.childName)
            .font(.system(.title, design: .rounded, weight: .heavy))
    }

    @ViewBuilder
    private var elapsed: some View {
        if let elapsedText = summary.elapsedText {
            BigNumberText(text: elapsedText, numberSize: numberSize, wordSize: wordSize)
        }
    }

    private func bar(_ label: String, fraction: Double, tone: Tone) -> some View {
        HStack(spacing: 8) {
            Text(label)
                .font(.system(.headline, design: .rounded, weight: .bold))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(width: barLabelWidth, alignment: .leading)
            GeometryReader { proxy in
                Capsule()
                    .fill(tone.color)
                    .frame(width: max(proxy.size.width * (hasArrived || reduceMotion ? fraction : 0), proxy.size.height))
                    .animation(reduceMotion ? nil : .easeOut(duration: 0.7).delay(0.25), value: hasArrived)
            }
            .frame(height: 26)
        }
    }

    private var week: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(summary.weekText)
                .font(.system(.headline, design: .rounded, weight: .bold))
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 8) {
                ForEach(0..<summary.weekDots, id: \.self) { index in
                    weekDot(isGoal: index < summary.goalsThisWeek)
                }
            }
            .accessibilityHidden(true)
        }
    }

    @ViewBuilder
    private func weekDot(isGoal: Bool) -> some View {
        Group {
            if isGoal {
                Circle()
                    .fill(AppPalette.gold.color)
                    .overlay {
                        Image(systemName: "checkmark")
                            .font(.system(size: min(dotSize, 52) * 0.4, weight: .black))
                    }
            } else {
                Circle()
                    .strokeBorder(AppPalette.node.color, style: StrokeStyle(lineWidth: 2.5, dash: [5, 4]))
            }
        }
        // 列の幅に合わせて縮むが、高さは広がらないように両方を止める
        .frame(maxWidth: min(dotSize, 52), maxHeight: min(dotSize, 52))
        .frame(height: min(dotSize, 52))
    }
}

#if DEBUG
#Preview("きのうより はやい") {
    GoalView(
        summary: GoalSummary(childName: "はると", todayMinutes: 22, differenceFromPrevious: -2, goalsThisWeek: 4),
        onBackToRace: {}
    )
}

#Preview("やすみの あと") {
    GoalView(
        summary: GoalSummary(
            childName: "はると", todayMinutes: 22, differenceFromPrevious: -2, goalsThisWeek: 1, isPreviousYesterday: false
        ),
        onBackToRace: {}
    )
}

#Preview("はじめての日") {
    GoalView(
        summary: GoalSummary(childName: "はると", todayMinutes: 31, differenceFromPrevious: nil, goalsThisWeek: 1),
        onBackToRace: {}
    )
}
#endif
