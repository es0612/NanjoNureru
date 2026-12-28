import XCTest

/// 遊んでいる最中のボタンの文言が「長押しでぬる」であることを確かめる。
/// 撃つことを思わせる言葉（発射）を画面に出さない（年齢区分の答えの根拠。store/age-rating.md）。
final class FireButtonLabelUITests: XCTestCase {
    @MainActor
    func testButtonSaysPaintNotFire() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["forceGame", "debugReady"]
        app.launch()

        XCTAssertTrue(app.buttons["スタート"].waitForExistence(timeout: 30), "スタートが出ない")
        app.buttons["スタート"].tap()

        XCTAssertTrue(app.staticTexts["長押しでぬる"].waitForExistence(timeout: 10), "ボタンに「長押しでぬる」が出ていない")
        XCTAssertFalse(app.staticTexts["長押しで発射"].exists, "ボタンに「長押しで発射」が残っている")
        print("[UITEST] fire-button label=長押しでぬる")
    }
}
