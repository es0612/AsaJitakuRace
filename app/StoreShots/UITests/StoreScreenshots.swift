import XCTest

/// ストア用の 4 枚を、本物の画面を人と同じ順に押して撮る。見本は `ShotsApp` が入れる。
final class StoreScreenshots: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    func testRaceToGoal() {
        launch()
        shoot("1-race")
        tapButton("label BEGINSWITH 'はると、'")
        XCTAssertTrue(app.staticTexts["あと 1 こ"].waitForExistence(timeout: 10))
        shoot("2-preparation")
        tapButton("label == 'ランドセル、まだ'")
        XCTAssertTrue(app.buttons["レースに もどる"].waitForExistence(timeout: 10))
        let goal = app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS 'きのうより 2 ふん はやい'")).firstMatch
        XCTAssertTrue(goal.waitForExistence(timeout: 10), "ゴールの差が見本どおりでない")
        shoot("3-goal")
    }

    @MainActor
    func testSettings() {
        launch()
        tapButton("label == 'おとなの せってい'")
        // 足し算を読んで答える（例「17 + 8 は？」）
        let question = app.staticTexts.matching(NSPredicate(format: "label ENDSWITH 'は？'")).firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 10))
        let numbers = question.label.split(whereSeparator: { !$0.isNumber }).compactMap { Int($0) }
        XCTAssertEqual(numbers.count, 2)
        let field = app.textFields["答え"]
        field.tap()
        field.typeText(String(numbers.reduce(0, +)))
        tapButton("label == '設定をひらく'")
        tapButton("label CONTAINS '6:50 から 40 分'")
        XCTAssertTrue(app.navigationBars["子どもを直す"].waitForExistence(timeout: 10))
        shoot("4-settings")
    }

    @MainActor
    private func launch() {
        XCUIDevice.shared.orientation = .portrait
        app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ja)", "-AppleLocale", "ja_JP"]
        app.launch()
        XCTAssertTrue(app.navigationBars["きょうのレース"].waitForExistence(timeout: 60))
    }

    @MainActor
    private func tapButton(_ predicate: String) {
        let button = app.buttons.matching(NSPredicate(format: predicate)).firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 10), "ボタンが無い: \(predicate)")
        button.tap()
    }

    @MainActor
    private func shoot(_ name: String) {
        // 画面の切り替わりが終わるのを待つ
        Thread.sleep(forTimeInterval: 2)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
