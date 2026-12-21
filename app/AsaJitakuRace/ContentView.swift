import SwiftUI
import SwiftData

/// 入口。いまは子どもを選んで、じゅんび画面（#3）へ進むだけ。きょうのレース画面（#4）ができたら置き換える。
struct ContentView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Child.sortOrder) private var children: [Child]

    var body: some View {
        NavigationStack {
            List {
                if children.isEmpty {
                    Text("こどもが まだ いません")
                        .font(.system(.title3, design: .rounded, weight: .bold))
                    #if DEBUG
                    Button("ためしの データを いれる") {
                        PreparationSample.insert(into: context)
                    }
                    .frame(minHeight: 56)
                    #endif
                } else {
                    ForEach(children) { child in
                        NavigationLink {
                            PreparationView(viewModel: PreparationViewModel(child: child, context: context))
                        } label: {
                            Text(child.name)
                                .font(.system(.title2, design: .rounded, weight: .bold))
                                .frame(minHeight: 56)
                        }
                    }
                }
            }
            .navigationTitle("あさじたくレース")
        }
    }
}

#if DEBUG
/// シミュレータで画面を確かめるための見本（試作と同じ「はると」と 5 つのやること）
enum PreparationSample {
    static let taskNames = ["かおを あらう", "ふくを きがえる", "あさごはん", "はみがき", "ランドセル"]

    @MainActor
    static func insert(into context: ModelContext) {
        let child = Child(name: "はると", colorName: "blue", sortOrder: 0, startMinuteOfDay: 410, preparationMinutes: 40)
        context.insert(child)
        for (index, name) in taskNames.enumerated() {
            let task = ChoreTask(name: name, sortOrder: index)
            context.insert(task)
            child.tasks.append(task)
        }
        try? context.save()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: [Child.self, ChoreTask.self, DayRecord.self, Household.self], inMemory: true)
}
#endif
