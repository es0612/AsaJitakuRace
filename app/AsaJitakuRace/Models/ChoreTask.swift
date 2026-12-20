import Foundation
import SwiftData

/// 子どもごとのやること 1 つ（例「はみがき」）。Swift の `Task` と名前がぶつからないように ChoreTask にしている。
@Model
final class ChoreTask {
    /// その日の記録で「済んだ」を指すための ID
    var id: UUID
    var name: String
    /// 並び順（小さいほど上）
    var sortOrder: Int
    var child: Child?

    init(id: UUID = UUID(), name: String, sortOrder: Int, child: Child? = nil) {
        self.id = id
        self.name = name
        self.sortOrder = sortOrder
        self.child = child
    }
}
