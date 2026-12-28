import SwiftUI

/// ゴール画面（試作の 3 画面目）。かかった時間と、前に走った日の自分との差を見せる。
/// 出す文は `GoalSummary`（View の外の純粋な型）が決める。
struct GoalView: View {
    let summary: GoalSummary
    /// 「レースにもどる」を押したときに呼ぶ
    let onBackToRace: () -> Void

    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 56
    @ScaledMetric(relativeTo: .largeTitle) private var elapsedSize: CGFloat = 48

    init(summary: GoalSummary, onBackToRace: @escaping () -> Void) {
        self.summary = summary
        self.onBackToRace = onBackToRace
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 12) {
                    Text(summary.childName)
                        .font(.system(.title, design: .rounded, weight: .heavy))
                    Text(GoalSummary.headline)
                        .font(.system(size: headlineSize, weight: .heavy, design: .rounded))
                        .foregroundStyle(PreparationPalette.pop)
                        .minimumScaleFactor(0.5)
                        .lineLimit(1)
                    if let elapsedText = summary.elapsedText {
                        Text(elapsedText)
                            .font(.system(size: elapsedSize, weight: .heavy, design: .rounded))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Text(summary.comparisonText)
                        .font(.system(.title2, design: .rounded, weight: .bold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(summary.accessibilityLabel)

                Text(summary.weekText)
                    .font(.system(.title3, design: .rounded, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)

                Button(action: onBackToRace) {
                    Text("レースに もどる")
                        .font(.system(.title2, design: .rounded, weight: .heavy))
                        .foregroundStyle(PreparationPalette.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, minHeight: 64)
                        .background(RoundedRectangle(cornerRadius: 18).fill(PreparationPalette.card))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .strokeBorder(PreparationPalette.pop, lineWidth: 3)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 18))
                }
                .buttonStyle(.plain)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 18)
            .padding(.vertical, 24)
        }
        .background(PreparationPalette.background)
        .foregroundStyle(PreparationPalette.ink)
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
