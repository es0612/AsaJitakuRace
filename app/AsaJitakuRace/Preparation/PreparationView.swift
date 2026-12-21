import SwiftUI
import SwiftData

/// じゅんび画面（試作の 2 画面目）。子どもが自分のやることを 1 つずつ済ませる。
struct PreparationView: View {
    @State private var viewModel: PreparationViewModel
    /// 全部済んだときに呼ぶ（ゴール画面 #5 へ進む入口。まだ無いので呼ぶ側が決める）
    var onAllDone: () -> Void = {}

    @ScaledMetric(relativeTo: .largeTitle) private var headlineSize: CGFloat = 56
    @ScaledMetric(relativeTo: .title2) private var checkSize: CGFloat = 30

    init(viewModel: PreparationViewModel, onAllDone: @escaping () -> Void = {}) {
        _viewModel = State(initialValue: viewModel)
        self.onAllDone = onAllDone
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(viewModel.title)
                    .font(.system(.title, design: .rounded, weight: .heavy))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text(viewModel.headline)
                    .font(.system(size: headlineSize, weight: .heavy, design: .rounded))
                    .foregroundStyle(PreparationPalette.pop)
                    .frame(maxWidth: .infinity)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.vertical, 4)

                ForEach(viewModel.rows) { row in
                    rowButton(row)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
        }
        .background(PreparationPalette.background)
        .foregroundStyle(PreparationPalette.ink)
        .onAppear { viewModel.refresh() }
        .onChange(of: viewModel.isComplete) { _, isComplete in
            if isComplete { onAllDone() }
        }
    }

    private func rowButton(_ row: PreparationRow) -> some View {
        Button {
            viewModel.toggle(row.id)
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .strokeBorder(row.isDone ? PreparationPalette.done : PreparationPalette.checkBorder, lineWidth: 3)
                    .background(Circle().fill(row.isDone ? PreparationPalette.done : Color.clear))
                    .frame(width: checkSize, height: checkSize)
                Text(row.name)
                    .font(.system(.title2, design: .rounded, weight: .bold))
                    .strikethrough(row.isDone)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(row.isDone ? PreparationPalette.doneBackground : PreparationPalette.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(row.isDone ? PreparationPalette.done : PreparationPalette.rowBorder, lineWidth: 2)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
        .accessibilityAddTraits(.isButton)
    }
}

/// 試作（docs/prototype.html）の色
enum PreparationPalette {
    static let background = Color(red: 0xF4 / 255, green: 0xFB / 255, blue: 0xFF / 255)
    static let ink = Color(red: 0x1D / 255, green: 0x1A / 255, blue: 0x10 / 255)
    static let card = Color.white
    static let pop = Color(red: 0xFF / 255, green: 0x5A / 255, blue: 0x36 / 255)
    static let rowBorder = Color(red: 0xD6 / 255, green: 0xE6 / 255, blue: 0xF2 / 255)
    static let checkBorder = Color(red: 0x9F / 255, green: 0xB7 / 255, blue: 0xC8 / 255)
    static let done = Color(red: 0x5B / 255, green: 0xC2 / 255, blue: 0x7A / 255)
    static let doneBackground = Color(red: 0xDF / 255, green: 0xF3 / 255, blue: 0xE4 / 255)
}
