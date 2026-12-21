import SwiftData
import SwiftUI
import XCTest
@testable import AsaJitakuRace

/// 一時の確認用（PR #9 の画面のスクショ。リポには入れない）
@MainActor
final class ZZSimCheckTests: XCTestCase {
    private func make(done: Int) throws -> (ModelContainer, PreparationViewModel) {
        let container = try ModelContainer(
            for: Child.self, ChoreTask.self, DayRecord.self, Household.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        let context = container.mainContext
        PreparationSample.insert(into: context)
        let child = try context.fetch(FetchDescriptor<Child>()).first!
        let vm = PreparationViewModel(child: child, context: context)
        for task in child.tasks.sorted(by: { $0.sortOrder < $1.sortOrder }).prefix(done) {
            vm.toggle(task.id)
        }
        return (container, vm)
    }

    func test01_twoDone() throws {
        let (container, vm) = try make(done: 2)
        SimSnapshot.capture("asa-01-2done", in: self, NavigationStack { PreparationView(viewModel: vm) }.modelContainer(container))
    }

    func test02_allDone() throws {
        let (container, vm) = try make(done: 5)
        SimSnapshot.capture("asa-02-alldone", in: self, NavigationStack { PreparationView(viewModel: vm) }.modelContainer(container))
    }

    func test03_xxxl() throws {
        let (container, vm) = try make(done: 2)
        SimSnapshot.capture("asa-03-xxxl", in: self, NavigationStack { PreparationView(viewModel: vm) }
            .environment(\.dynamicTypeSize, .xxxLarge).modelContainer(container))
    }

    func test04_list() throws {
        let (container, _) = try make(done: 0)
        SimSnapshot.capture("asa-04-list", in: self, ContentView().modelContainer(container))
    }

    func test05_voiceOverLabels() throws {
        let (_, vm) = try make(done: 2)
        print("SIMCHECK-LABELS", vm.rows.map(\.accessibilityLabel).joined(separator: " / "))
    }
}
