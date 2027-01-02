import SwiftUI
import SwiftData

/// じゅんび画面。子どもが自分のやることを 1 つずつ済ませる。済ませるたびに、上のコースで走る子が 1 つ進む。
struct PreparationView: View {
    @State private var viewModel: PreparationViewModel
    /// 全部済んだときに呼ぶ（ゴール画面へ進む。行き先は呼ぶ側が決める）
    var onAllDone: () -> Void = {}

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @ScaledMetric(relativeTo: .largeTitle) private var numberSize: CGFloat = 68
    @ScaledMetric(relativeTo: .largeTitle) private var wordSize: CGFloat = 32
    @ScaledMetric(relativeTo: .title2) private var checkSize: CGFloat = 36
    /// 走る子が旗に着くのを見せてから、ゴールへ進むための待ち
    @State private var goalTask: Task<Void, Never>? = nil
    /// 横向きの iPhone の、左右の余白の幅
    @State private var sideInset: CGFloat = 0

    init(viewModel: PreparationViewModel, onAllDone: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onAllDone = onAllDone
    }

    private var tone: Tone { AppPalette.child(named: viewModel.child.colorName) }
    private var scale: CGFloat { horizontalSizeClass == .regular ? 1.6 : 1 }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(viewModel.title)
                        .font(.system(.title2, design: .rounded, weight: .heavy))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    // 「ぜんぶ できた！」には大きい数字が無い。同じ高さを取っておき、下のコースが動かないようにする
                    ZStack(alignment: .leadingLastTextBaseline) {
                        BigNumberText(text: "0", numberSize: numberSize, wordSize: wordSize)
                            .hidden()
                        BigNumberText(text: viewModel.headline, numberSize: numberSize, wordSize: wordSize)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 18 * scale)
                .padding(.bottom, 12)
                .background(AppPalette.sky.color)

                course

                VStack(spacing: 10) {
                    ForEach(viewModel.rows) { row in
                        rowButton(row)
                    }
                }
                .padding(.horizontal, 18 * scale)
                .padding(.vertical, 18)
                .background(AppPalette.page.color)
            }
        }
        .onGeometryChange(for: CGFloat.self) { max($0.safeAreaInsets.leading, $0.safeAreaInsets.trailing) } action: { sideInset = $0 }
        // 引っぱったときも、上は空、下は一覧の地に見える
        .background {
            VStack(spacing: 0) {
                AppPalette.sky.color
                AppPalette.page.color
            }
            .ignoresSafeArea()
        }
        .foregroundStyle(AppPalette.ink.color)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .sensoryFeedback(.impact, trigger: viewModel.progress.done)
        .onAppear { viewModel.refresh() }
        .onChange(of: viewModel.isComplete) { _, isComplete in
            goalTask?.cancel()
            guard isComplete else { return }
            goalTask = Task {
                if !reduceMotion { try? await Task.sleep(for: .milliseconds(650)) }
                // 待つ間に戻したときは進まない
                guard !Task.isCancelled, viewModel.isComplete else { return }
                onAllDone()
            }
        }
    }

    /// 自分のコース。点線の丸を動かすため、5 秒ごとに描き直す
    private var course: some View {
        TimelineView(.periodic(from: .now, by: 5)) { _ in
            RaceTrackView(lane: viewModel.lane, scale: scale, sideInset: sideInset)
        }
        .padding(.top, 14 * scale)
        .padding(.bottom, 12 * scale)
        .background(AppPalette.card.color)
    }

    private func rowButton(_ row: PreparationRow) -> some View {
        Button {
            viewModel.toggle(row.id)
        } label: {
            HStack(spacing: 14) {
                check(isDone: row.isDone)
                Text(row.name)
                    .font(.system(.title2, design: .rounded, weight: .heavy))
                    .strikethrough(row.isDone)
                    .foregroundStyle(row.isDone ? AppPalette.inkSoft.color : AppPalette.ink.color)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
            .background(AppPalette.card.color, in: RoundedRectangle(cornerRadius: 20))
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(PressDimStyle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }

    private func check(isDone: Bool) -> some View {
        Circle()
            .fill(isDone ? tone.color : AppPalette.card.color)
            .overlay {
                if isDone {
                    Image(systemName: "checkmark")
                        .font(.system(size: checkSize * 0.5, weight: .black))
                        .foregroundStyle(.white)
                } else {
                    Circle().strokeBorder(AppPalette.node.color, lineWidth: 3)
                }
            }
            .frame(width: checkSize, height: checkSize)
            .animation(reduceMotion ? nil : .spring(duration: 0.3, bounce: 0.4), value: isDone)
    }
}
