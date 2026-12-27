import Foundation
import Testing
@testable import AsaJitakuRace

/// #25: 朝の間だけ画面を消さない
struct ScreenAwakeTests {
    /// 6:50 と 7:00 に始める 2 人、7:30 に出発
    private func keep(at now: Int, allFinished: Bool = false, departure: Int? = 450, starts: [Int] = [410, 420]) -> Bool {
        ScreenAwake.shouldKeepAwake(
            nowMinuteOfDay: now,
            startMinutesOfDay: starts,
            departureMinuteOfDay: departure,
            allFinished: allFinished
        )
    }

    @Test func いちばん早い子の30分前から消さない() {
        #expect(keep(at: 379) == false) // 6:19
        #expect(keep(at: 380) == true) // 6:20
    }

    @Test func 出発の15分後にふだんどおりに戻す() {
        #expect(keep(at: 464) == true) // 7:44
        #expect(keep(at: 465) == false) // 7:45
    }

    @Test func 全員ゴールしたら出発前でも戻す() {
        #expect(keep(at: 430, allFinished: true) == false)
    }

    @Test func 子どもがいない_出発時刻が無いときは消す() {
        #expect(keep(at: 430, starts: []) == false)
        #expect(keep(at: 430, departure: nil) == false)
    }

    @Test func 昼や夜は消す() {
        #expect(keep(at: 12 * 60) == false)
        #expect(keep(at: 0) == false)
    }

    private func lane(done: Int, total: Int) -> RaceLane {
        let calendar = Calendar(identifier: .gregorian)
        let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 28, hour: 7))!
        return RaceLane(
            name: "はると",
            colorName: "blue",
            startMinuteOfDay: 410,
            preparationMinutes: 25,
            startedAt: now.addingTimeInterval(-600),
            progress: ProgressSummary(done: done, total: total),
            now: now
        )
    }

    @Test func やることのある子が全員ゴールしたかを数える() {
        #expect(ScreenAwake.allFinished([lane(done: 5, total: 5), lane(done: 3, total: 3)]) == true)
        #expect(ScreenAwake.allFinished([lane(done: 5, total: 5), lane(done: 1, total: 3)]) == false)
        // やることが無い子は数えない
        #expect(ScreenAwake.allFinished([lane(done: 5, total: 5), lane(done: 0, total: 0)]) == true)
        #expect(ScreenAwake.allFinished([lane(done: 0, total: 0)]) == false)
        #expect(ScreenAwake.allFinished([]) == false)
    }
}
