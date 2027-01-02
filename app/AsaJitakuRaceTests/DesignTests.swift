import CoreGraphics
import Foundation
import Testing
@testable import AsaJitakuRace

// MARK: - 色の見やすさ

struct AppPaletteTests {
    private func luminance(_ tone: Tone) -> Double {
        let channels = [16, 8, 0].map { shift -> Double in
            let value = Double((tone.hex >> UInt32(shift)) & 0xFF) / 255
            return value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * channels[0] + 0.7152 * channels[1] + 0.0722 * channels[2]
    }

    private func ratio(_ first: Tone, _ second: Tone) -> Double {
        let (a, b) = (luminance(first), luminance(second))
        return (max(a, b) + 0.05) / (min(a, b) + 0.05)
    }

    @Test func 文字は地の上で読める() {
        for ground in [AppPalette.sky, AppPalette.skyLight, AppPalette.card, AppPalette.goalLane, AppPalette.page, AppPalette.sun, AppPalette.gold] {
            #expect(ratio(AppPalette.ink, ground) >= 4.5, "\(String(ground.hex, radix: 16))")
        }
        #expect(ratio(AppPalette.inkSoft, AppPalette.card) >= 4.5)
        #expect(ratio(AppPalette.onGround, AppPalette.ground) >= 4.5)
    }

    /// 頭文字と「ゴール！」は大きい文字、コースの線と丸は絵なので 3 以上
    @Test func 大きい白い文字と_コースの線が見える() {
        for name in ChildColor.allCases.map(\.rawValue) {
            #expect(ratio(AppPalette.child(named: name), AppPalette.card) >= 3, "\(name)")
        }
        #expect(ratio(AppPalette.card, AppPalette.sun) >= 3)
        #expect(ratio(AppPalette.node, AppPalette.card) >= 3)
    }

    @Test func 子どもの色はどれも違い_知らない名前は青にする() {
        let tones = ChildColor.allCases.map { AppPalette.child(named: $0.rawValue).hex }
        #expect(Set(tones).count == tones.count)
        #expect(AppPalette.child(named: "むらさき") == AppPalette.child(named: "blue"))
    }
}

// MARK: - 数字を大きくする文

struct BigNumberTextTests {
    @Test func 数字とことばに分け_つなぐと元の文に戻る() {
        let parts = BigNumberText.parts(of: "あと 12 こ")
        #expect(parts.map(\.text) == ["あと ", "12", " こ"])
        #expect(parts.map(\.isNumber) == [false, true, false])
        #expect(BigNumberText.parts(of: "ぜんぶ できた！").map(\.text) == ["ぜんぶ できた！"])
        #expect(BigNumberText.parts(of: "").isEmpty)
    }
}

// MARK: - コースの並び

struct RaceTrackLayoutTests {
    @Test func 済んだ数だけ右へ進み_全部済むと最後の丸に着く() {
        let layout = RaceTrackLayout(width: 390, total: 5)
        #expect(layout.x(step: 0) == layout.startX)
        #expect(layout.x(step: 1) > layout.x(step: 0))
        #expect(layout.x(step: 5) == layout.goalX)
        #expect(layout.x(step: 9) == layout.goalX)
        #expect(layout.x(step: -1) == layout.startX)
    }

    @Test func 旗は画面の中にあり_ゴールした子と重ならない() {
        for (width, scale) in [(CGFloat(320), CGFloat(1)), (390, 1), (1024, 1.6)] {
            let layout = RaceTrackLayout(width: width, total: 5, scale: scale)
            #expect(layout.flagX + 32 * scale <= width)
            #expect(layout.goalX + layout.faceSize * 0.65 <= layout.flagX)
        }
    }

    @Test func やることが多くても_丸はくっつかない() {
        let layout = RaceTrackLayout(width: 320, total: 20)
        #expect(layout.nodeSize < layout.spacing)
        #expect(layout.nodeSize > 0)
    }

    @Test func やることが無ければ_スタートにいる() {
        let layout = RaceTrackLayout(width: 390, total: 0)
        #expect(layout.x(step: 0) == layout.startX)
        #expect(layout.x(step: 3) == layout.startX)
    }
}

// MARK: - 太陽

struct MorningSunTests {
    @Test func いちばん早い子の時刻から_出る時刻へ進む() {
        func progress(_ now: Int) -> Double {
            MorningSun.progress(nowMinuteOfDay: now, startMinutesOfDay: [435, 410], departureMinuteOfDay: 450)
        }
        #expect(progress(410) == 0)
        #expect(progress(430) == 0.5)
        #expect(progress(450) == 1)
        #expect(progress(300) == 0)
        #expect(progress(1200) == 1)
    }

    @Test func 時刻が決まっていないときは_まん中にする() {
        #expect(MorningSun.progress(nowMinuteOfDay: 430, startMinutesOfDay: [], departureMinuteOfDay: 450) == 0.5)
        #expect(MorningSun.progress(nowMinuteOfDay: 430, startMinutesOfDay: [410], departureMinuteOfDay: nil) == 0.5)
        #expect(MorningSun.progress(nowMinuteOfDay: 430, startMinutesOfDay: [450], departureMinuteOfDay: 450) == 0.5)
    }
}

// MARK: - ゴールの棒と丸

struct GoalPictureTests {
    private func summary(_ minutes: Int?, _ difference: Int?, goals: Int = 4) -> GoalSummary {
        GoalSummary(childName: "はると", todayMinutes: minutes, differenceFromPrevious: difference, goalsThisWeek: goals)
    }

    @Test func 長いほうの棒を1にする() {
        let faster = summary(20, -5)
        #expect(faster.previousMinutes == 25)
        #expect(faster.bars?.previous == 1)
        #expect(faster.bars?.today == 0.8)
        let slower = summary(25, 5)
        #expect(slower.bars?.previous == 0.8)
        #expect(slower.bars?.today == 1)
    }

    @Test func 比べられない日は棒を出さず_0分でも割り算で落ちない() {
        #expect(summary(20, nil).bars == nil)
        #expect(summary(nil, nil).bars == nil)
        #expect(summary(0, 0).bars?.today == 0)
    }

    @Test func こんしゅうの丸は5つ_超えたら走った日の数() {
        #expect(summary(20, nil, goals: 2).weekDots == 5)
        #expect(summary(20, nil, goals: 6).weekDots == 6)
    }

    @Test func 比べた日の名前は_きのうか_まえ() {
        var summary = summary(20, -5)
        #expect(summary.previousLabel == "きのう")
        summary.isPreviousYesterday = false
        #expect(summary.previousLabel == "まえ")
    }
}

// MARK: - 上の空の文

struct HeaderTextTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar
    }()

    private func at(_ hour: Int, _ minute: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 24, hour: hour, minute: minute))!
    }

    @Test func 残りは分の読みまで変わり_時刻になったらじかんです() {
        func text(_ now: Date) -> String {
            RaceBoardText.minutesLeft(departureMinuteOfDay: 455, now: now, calendar: calendar)
        }
        #expect(text(at(7, 12)) == "23 ぷん")
        #expect(text(at(7, 13)) == "22 ふん")
        #expect(text(at(7, 35)) == "じかんです")
    }

    @Test func 読み上げは残りと今の時刻を読む() {
        #expect(
            RaceBoardText.headerReading(departureMinuteOfDay: 455, now: at(7, 12), calendar: calendar)
                == "でかけるまで のこり 23 分、いま 7:12"
        )
        #expect(RaceBoardText.headerReading(departureMinuteOfDay: nil, now: at(7, 12), calendar: calendar) == "いま 7:12")
    }
}
