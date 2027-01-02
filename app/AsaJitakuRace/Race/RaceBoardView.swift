import SwiftData
import SwiftUI
import UIKit

/// きょうのレース画面（試作の 1 画面目）。きょうだい全員の進み具合を、それぞれの自分のペースと一緒に並べる。
/// 表示の計算は `RaceLane` と `RaceBoardText`（View の外の純粋な型）が行う。
struct RaceBoardView: View {
    private let clock: any RaceClock
    private let calendar: Calendar

    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Query(sort: \Child.sortOrder) private var children: [Child]
    @Query private var households: [Household]

    /// レース → じゅんび → ゴール の移り変わり
    @State private var flow: RaceFlow
    /// 開いている保護者の設定（#10）
    @State private var parentEntry: ParentEntry? = nil

    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 62
    @ScaledMetric(relativeTo: .largeTitle) private var wordSize: CGFloat = 26

    init(clock: any RaceClock = SystemRaceClock(), calendar: Calendar = .current) {
        self.clock = clock
        self.calendar = calendar
        _flow = State(initialValue: RaceFlow(clock: clock, calendar: calendar))
    }

    var body: some View {
        NavigationStack(path: $flow.path) {
            // 目印と残り時間を動かすため、5 秒ごとに描き直す（0 時から数えるので、分の変わり目にそろう）
            TimelineView(.periodic(from: calendar.startOfDay(for: clock.now), by: 5)) { _ in
                board(now: clock.now)
            }
            .foregroundStyle(AppPalette.ink.color)
            // 「もどる」の名前に使う。レースでは空を広く見せるため、上のバーは出さない
            .navigationTitle("きょうのレース")
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: RaceRoute.self) { route in
                destination(for: route)
                    // iPad は離れて見るので、じゅんびとゴールの字も大きくする（もっと大きい設定なら、それに従う）
                    .dynamicTypeSize((isWide ? DynamicTypeSize.accessibility1 : DynamicTypeSize.xSmall)...DynamicTypeSize.accessibility5)
            }
        }
        .tint(AppPalette.ink.color)
        // 朝の空の画面なので、端末が暗い表示でも明るいまま出す
        .preferredColorScheme(.light)
        // 朝の間だけ画面を自動で消さない（#25）。じゅんびの画面を出している間も効くよう、NavigationStack の外で見る
        .background {
            TimelineView(.periodic(from: calendar.startOfDay(for: clock.now), by: 5)) { _ in
                let keepAwake = shouldKeepAwake(now: clock.now)
                Color.clear
                    .onChange(of: keepAwake, initial: true) { _, keep in
                        UIApplication.shared.isIdleTimerDisabled = keep
                    }
            }
        }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { flow.returnToApp() }
        }
        .sheet(item: $parentEntry) { ParentSheet(entry: $0) }
    }

    /// 裏に回ったとき・設定を開いているときは、ふだんどおりに消す
    private func shouldKeepAwake(now: Date) -> Bool {
        guard scenePhase == .active, parentEntry == nil else { return false }
        let minute = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        return ScreenAwake.shouldKeepAwake(
            nowMinuteOfDay: minute,
            startMinutesOfDay: children.map(\.startMinuteOfDay),
            departureMinuteOfDay: households.first?.departureMinuteOfDay,
            allFinished: ScreenAwake.allFinished(children.map { RaceLane(child: $0, now: now, calendar: calendar) })
        )
    }

    @ViewBuilder
    private func destination(for route: RaceRoute) -> some View {
        switch route {
        case let .preparation(id):
            if let child = children.first(where: { $0.persistentModelID == id }) {
                PreparationView(
                    viewModel: PreparationViewModel(child: child, context: context, clock: clock, calendar: calendar)
                ) {
                    flow.finishPreparation(of: child)
                }
            }
        case let .goal(summary):
            GoalView(summary: summary) { flow.backToRace() }
        }
    }

    /// 子どもがいるときは足し算に答えてから、まだいない初回はそのまま設定を開く
    private func openSettings() {
        parentEntry = ParentEntry.initial(childCount: children.count)
    }

    /// リビングの iPad を離れて見ても読めるように、幅が広いときは大きくする
    private var isWide: Bool { horizontalSizeClass == .regular }

    private var scale: CGFloat { isWide ? 1.6 : 1 }

    private func board(now: Date) -> some View {
        let hasMarker = children.contains { RaceLane(child: $0, now: now, calendar: calendar).expectedFraction != nil }
        return GeometryReader { proxy in
            let sideInset = max(proxy.safeAreaInsets.leading, proxy.safeAreaInsets.trailing)
            let isLow = proxy.size.height < 680
            ScrollView {
                VStack(spacing: 0) {
                    VStack(spacing: 0) {
                        header(now: now, sideInset: sideInset, isLow: isLow)
                        if children.isEmpty {
                            emptyMessage
                        }
                        VStack(spacing: 10 * scale) {
                            ForEach(children) { child in
                                Button {
                                    flow.openPreparation(of: child)
                                } label: {
                                    RaceLaneRow(
                                        lane: RaceLane(child: child, now: now, calendar: calendar),
                                        isWide: isWide,
                                        scale: scale,
                                        sideInset: sideInset
                                    )
                                }
                                .buttonStyle(PressDimStyle())
                            }
                        }
                        .padding(.bottom, 10 * scale)
                    }
                    .background(AppPalette.sky.color)

                    ground(hasMarker: hasMarker, isLow: isLow)
                }
                .frame(minHeight: proxy.size.height)
            }
        }
        // 下へ送ったときに、名前などの字が時計の行と重ならないようにする
        .overlay(alignment: .top) {
            AppPalette.sky.color
                .ignoresSafeArea(edges: .top)
                .frame(height: 0)
        }
        // 引っぱったときも、上は空、下は地面に見える
        .background {
            VStack(spacing: 0) {
                AppPalette.sky.color
                AppPalette.ground.color
            }
            .ignoresSafeArea()
        }
    }

    // MARK: 空

    private func header(now: Date, sideInset: CGFloat, isLow: Bool) -> some View {
        let clockText = RaceBoardText.clock(now: now, calendar: calendar)
        let departure = households.first?.departureMinuteOfDay
        return VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(departure == nil ? "いま" : "でかけるまで")
                        .font(.system(isWide ? .largeTitle : .title3, design: .rounded, weight: .heavy))
                    BigNumberText(
                        text: departure.map { RaceBoardText.minutesLeft(departureMinuteOfDay: $0, now: now, calendar: calendar) } ?? clockText,
                        numberSize: numberSize * scale,
                        wordSize: wordSize * scale
                    )
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(RaceBoardText.headerReading(departureMinuteOfDay: departure, now: now, calendar: calendar))
                .accessibilityAddTraits(.isHeader)

                Spacer(minLength: 0)

                Button(action: openSettings) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 20 * scale, weight: .bold))
                        .frame(width: 48 * scale, height: 48 * scale)
                        .background(AppPalette.skyLight.color, in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(PressDimStyle())
                .accessibilityLabel("おとなの せってい")
            }
            .padding(.horizontal, 18 * scale)
            .padding(.top, 10)

            MorningSky(
                progress: MorningSun.progress(
                    nowMinuteOfDay: calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now),
                    startMinutesOfDay: children.map(\.startMinuteOfDay),
                    departureMinuteOfDay: departure
                ),
                // 上に大きく今の時刻が出ているときは、太陽には書かない
                clockText: departure == nil ? "" : clockText,
                scale: scale,
                isLow: isLow
            )
            .padding(.horizontal, -sideInset)
        }
    }

    // MARK: 地面

    @ViewBuilder
    private func ground(hasMarker: Bool, isLow: Bool) -> some View {
        HStack(spacing: 12 * scale) {
            if hasMarker {
                Circle()
                    .strokeBorder(AppPalette.onGround.color, style: StrokeStyle(lineWidth: 2.5 * scale, dash: [4 * scale, 4 * scale]))
                    .frame(width: 24 * scale, height: 24 * scale)
                Text("てんせんの まる ＝ いまごろの めやす")
            } else if !children.isEmpty {
                Image(systemName: "hand.tap.fill")
                Text("じぶんの ところを おしてね")
            }
        }
        .font(.system(isWide ? .title2 : .subheadline, design: .rounded, weight: .bold))
        .foregroundStyle(AppPalette.onGround.color)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 18 * scale)
        .padding(.vertical, (isLow ? 14 : 18) * scale)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(AppPalette.ground.color)
        .accessibilityElement(children: .combine)
    }

    // MARK: はじめての日

    private var emptyMessage: some View {
        VStack(spacing: 18) {
            HStack(spacing: 28) {
                RunnerView(initial: "あ", color: AppPalette.child(named: "blue").color, size: 64)
                RunnerView(initial: "さ", color: AppPalette.child(named: "orange").color, size: 64, step: 1)
            }
            .padding(.bottom, 14)
            Text("こどもが まだ いません")
                .font(.system(.title3, design: .rounded, weight: .heavy))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("こどもを とうろくする", action: openSettings)
                .buttonStyle(BigButtonStyle())
            #if DEBUG
            Button("ためしの データを いれる") {
                RaceSample.insert(into: context, now: clock.now, calendar: calendar)
            }
            .frame(minHeight: 56)
            #endif
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(AppPalette.card.color)
    }
}

/// 子ども 1 人のコース: 名前・自分のペースとの差・あと N こ・走る子
private struct RaceLaneRow: View {
    let lane: RaceLane
    let isWide: Bool
    let scale: CGFloat
    let sideInset: CGFloat

    private var background: Color {
        switch lane.pace {
        case .notStarted: AppPalette.skyLight.color
        case .finished: AppPalette.goalLane.color
        default: AppPalette.card.color
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4 * scale) {
            // 大きい文字で横に収まらないときは縦に並べる
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 10 * scale) {
                    nameText.lineLimit(1)
                    paceText.lineLimit(1)
                    Spacer(minLength: 8)
                    remainingText.lineLimit(1)
                }
                VStack(alignment: .leading, spacing: 2) {
                    nameText
                    paceText
                    remainingText
                }
            }
            .padding(.horizontal, 18 * scale)

            RaceTrackView(lane: lane, scale: scale, sideInset: sideInset)
        }
        .padding(.top, 14 * scale)
        .padding(.bottom, 12 * scale)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(background)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(lane.accessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }

    private var nameText: some View {
        Text(lane.name)
            .font(.system(isWide ? .largeTitle : .title2, design: .rounded, weight: .heavy))
    }

    private var paceText: some View {
        Text(lane.paceText)
            .font(.system(isWide ? .title : .headline, design: .rounded, weight: .bold))
    }

    private var remainingText: some View {
        Text(lane.remainingText)
            .font(.system(isWide ? .largeTitle : .title3, design: .rounded, weight: .heavy))
            .monospacedDigit()
    }
}

#if DEBUG
/// シミュレータで画面を確かめるための見本。始める時刻の違う 3 人（ゴールへ進行中 2 人・まだの 1 人）
enum RaceSample {
    static let taskNames = ["かおを あらう", "ふくを きがえる", "あさごはん", "はみがき", "ランドセル"]

    @MainActor
    static func insert(into context: ModelContext, now: Date, calendar: Calendar) {
        let minute = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
        context.insert(Household(departureMinuteOfDay: min(minute + 23, 24 * 60 - 1)))
        // (名前, 色, 何分前に始めたか〔nil はまだ〕, 目安の分, 済んだ数)
        let samples: [(name: String, color: String, startedMinutesAgo: Int?, preparation: Int, done: Int)] = [
            ("はると", "blue", 20, 40, 4),
            ("ゆい", "orange", 15, 25, 2),
            ("そうた", "green", nil, 20, 0),
        ]
        for (order, sample) in samples.enumerated() {
            let start = sample.startedMinutesAgo.map { max(minute - $0, 0) } ?? min(minute + 5, 24 * 60 - 1)
            let child = Child(
                name: sample.name,
                colorName: sample.color,
                sortOrder: order,
                startMinuteOfDay: start,
                preparationMinutes: sample.preparation
            )
            context.insert(child)
            var ids: [UUID] = []
            for (index, name) in taskNames.enumerated() {
                let task = ChoreTask(name: name, sortOrder: index)
                context.insert(task)
                child.tasks.append(task)
                ids.append(task.id)
            }
            if sample.startedMinutesAgo != nil {
                let record = DayRecord(
                    day: calendar.startOfDay(for: now),
                    startedAt: RaceCalculator.date(minuteOfDay: start, sameDayAs: now, calendar: calendar),
                    doneTaskIDs: Array(ids.prefix(sample.done))
                )
                context.insert(record)
                child.records.append(record)
            }
        }
        try? context.save()
    }
}

#Preview {
    RaceBoardView()
        .modelContainer(for: [Child.self, ChoreTask.self, DayRecord.self, Household.self], inMemory: true)
}
#endif
