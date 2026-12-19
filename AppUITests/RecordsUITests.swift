import XCTest

/// タイトルの「きろく」を押して開き、「さいきん」に切り替え、「とじる」で閉じる。
/// 閉じた後にもう 1 回開ける（2 周目）ことまで確かめる。
final class RecordsUITests: XCTestCase {
    @MainActor
    func testOpenSwitchAndCloseTwice() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["debugTitle", "debugRecordsFull"]
        app.launch()

        for round in 1 ... 2 {
            let open = app.buttons["きろく"]
            XCTAssertTrue(open.waitForExistence(timeout: 30), "\(round) 回目: タイトルに「きろく」が出ない")
            open.tap()

            XCTAssertTrue(app.buttons["ランキング"].waitForExistence(timeout: 10), "\(round) 回目: 切り替えが出ない")
            XCTAssertTrue(app.staticTexts["1"].exists, "\(round) 回目: ランキングに 1 位が出ない")
            app.buttons["さいきん"].tap()
            XCTAssertTrue(app.buttons["さいきん"].isSelected, "\(round) 回目: 「さいきん」に切り替わらない")
            XCTAssertFalse(app.staticTexts["1"].exists, "\(round) 回目: さいきんに順位が残っている")

            app.buttons["とじる"].tap()
            XCTAssertTrue(open.waitForExistence(timeout: 10), "\(round) 回目: 閉じてタイトルに戻らない")
            print("[UITEST] records round=\(round) open-switch-close=ok")
        }
    }
}
