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
            .background(PreparationPalette.background)
            .foregroundStyle(PreparationPalette.ink)
            .navigationTitle("きょうのレース")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: openSettings) {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("おとなの せってい")
                }
            }
            .navigationDestination(for: RaceRoute.self) { route in
                destination(for: route)
            }
        }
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

    private func board(now: Date) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: isWide ? 24 : 12) {
                header(now: now)

                if children.isEmpty {
                    emptyMessage
                }

                ForEach(children) { child in
                    Button {
                        flow.openPreparation(of: child)
                    } label: {
                        RaceLaneRow(lane: RaceLane(child: child, now: now, calendar: calendar), isWide: isWide)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, isWide ? 40 : 18)
            .padding(.vertical, 14)
        }
    }

    private func header(now: Date) -> some View {
        let clockText = Text(RaceBoardText.clock(now: now, calendar: calendar))
            .font(.system(isWide ? .largeTitle : .title2, design: .rounded, weight: .heavy))
        let departureText = households.first.map { household in
            Text(RaceBoardText.departure(departureMinuteOfDay: household.departureMinuteOfDay, now: now, calendar: calendar))
                .font(.system(isWide ? .largeTitle : .title2, design: .rounded, weight: .heavy))
                .foregroundStyle(PreparationPalette.pop)
        }
        // 大きい文字で横に収まらないときは縦に並べる
        return ViewThatFits(in: .horizontal) {
            HStack {
                clockText
                Spacer(minLength: 12)
                departureText
            }
            VStack(alignment: .leading, spacing: 4) {
                clockText
                departureText
            }
        }
        .monospacedDigit()
    }

    @ViewBuilder
    private var emptyMessage: some View {
        Text("こどもが まだ いません")
            .font(.system(.title3, design: .rounded, weight: .bold))
        Button(action: openSettings) {
            Text("こどもを とうろくする")
                .font(.system(.title2, design: .rounded, weight: .heavy))
                .foregroundStyle(PreparationPalette.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 64)
                .background(RoundedRectangle(cornerRadius: 18).fill(PreparationPalette.card))
                .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(PreparationPalette.rowBorder, lineWidth: 2))
                .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
        #if DEBUG
        Button("ためしの データを いれる") {
            RaceSample.insert(into: context, now: clock.now, calendar: calendar)
        }
        .frame(minHeight: 56)
        #endif
    }
}

/// 子ども 1 人の行: 色つきの丸・名前・あと N こ・進み具合の棒・自分のペースとの差
private struct RaceLaneRow: View {
    let lane: RaceLane
    let isWide: Bool

    @ScaledMetric(relativeTo: .title2) private var faceSize: CGFloat = 48

    var body: some View {
        HStack(spacing: isWide ? 24 : 12) {
            Text(lane.initial)
                .font(.system(isWide ? .largeTitle : .title2, design: .rounded, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: isWide ? faceSize * 1.7 : faceSize, height: isWide ? faceSize * 1.7 : faceSize)
                .background(Circle().fill(RacePalette.color(named: lane.colorName)))

            VStack(alignment: .leading, spacing: isWide ? 12 : 6) {
                // 大きい文字で横に収まらないときは縦に並べる
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline) {
                        nameText
                        Spacer(minLength: 8)
                        remainingText
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        nameText
                        remainingText
                    }
                }

                RaceTrack(
                    fraction: lane.progress.fraction,
                    expectedFraction: lane.expectedFraction,
                    color: RacePalette.color(named: lane.colorName),
                    height: isWide ? 24 : 14
                )

                Text(lane.paceText)
                    .font(.system(isWide ? .title : .headline, design: .rounded, weight: .bold))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(isWide ? 24 : 14)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(PreparationPalette.card))
        .contentShape(RoundedRectangle(cornerRadius: 18))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(lane.accessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }

    private var nameText: some View {
        Text(lane.name)
            .font(.system(isWide ? .largeTitle : .title2, design: .rounded, weight: .heavy))
    }

    private var remainingText: some View {
        Text(lane.remainingText)
            .font(.system(isWide ? .largeTitle : .title3, design: .rounded, weight: .bold))
            .monospacedDigit()
    }
}

/// 進み具合の棒と、「予定ならここまで」の目印
private struct RaceTrack: View {
    let fraction: Double
    let expectedFraction: Double?
    let color: Color
    let height: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private let markerWidth: CGFloat = 4

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(RacePalette.track)
                Capsule()
                    .fill(color)
                    .frame(width: proxy.size.width * fraction)
                if let expectedFraction {
                    // 棒より上下に少し長くして、棒と重なっても見えるようにする
                    Capsule()
                        .fill(PreparationPalette.ink)
                        .frame(width: markerWidth, height: height + 10)
                        .offset(x: (proxy.size.width - markerWidth) * expectedFraction)
                }
            }
            .frame(height: proxy.size.height)
        }
        .frame(height: height)
        .padding(.vertical, 5)
        // 「視差効果を減らす」のときは動かさず、すぐ次の長さにする
        .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: fraction)
        .animation(reduceMotion ? nil : .linear(duration: 0.4), value: expectedFraction)
    }
}

/// 子どもの色（試作 docs/prototype.html の 3 色）
enum RacePalette {
    static let track = Color(red: 0xE3 / 255, green: 0xEE / 255, blue: 0xF7 / 255)

    /// `Child.colorName` を色にする。知らない名前なら青
    static func color(named name: String) -> Color {
        switch name {
        case "orange": Color(red: 0xFF / 255, green: 0x5A / 255, blue: 0x36 / 255)
        case "green": Color(red: 0x5B / 255, green: 0xC2 / 255, blue: 0x7A / 255)
        default: Color(red: 0x3A / 255, green: 0xA8 / 255, blue: 0xFF / 255)
        }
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
