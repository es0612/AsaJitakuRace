import SwiftUI
import SwiftData

struct ContentView: View {
    var body: some View {
        Text("あさじたくレース")
            .font(.largeTitle)
            .padding()
    }
}

#Preview {
    ContentView()
        .modelContainer(for: Item.self, inMemory: true)
}
