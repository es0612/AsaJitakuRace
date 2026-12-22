import SwiftUI
import SwiftData

/// 入口。きょうのレース画面（#4）から始める。
struct ContentView: View {
    var body: some View {
        RaceBoardView()
    }
}

#if DEBUG
#Preview {
    ContentView()
        .modelContainer(for: [Child.self, ChoreTask.self, DayRecord.self, Household.self], inMemory: true)
}
#endif
