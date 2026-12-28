import XCTest

/// 「まわりの人や物に気をつけて遊んでください」が、スタートの前に出て、始めたら消え、
/// タイトルへ戻って始め直した 2 周目にも出ることを確かめる。
final class SafetyNoteUITests: XCTestCase {
    private let note = "まわりの人や物に気をつけて遊んでください"

    @MainActor
    func testNoteShowsBeforeStartAndHidesWhilePlaying() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["forceGame", "debugReady"]
        app.launch()

        XCTAssertTrue(app.buttons["スタート"].waitForExistence(timeout: 30), "スタートが出ない")
        XCTAssertTrue(app.staticTexts[note].exists, "スタートの前に一言が出ていない")

        app.buttons["スタート"].tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: app.staticTexts[note])
        XCTAssertEqual(XCTWaiter.wait(for: [gone], timeout: 10), .completed, "始めた後も一言が残っている")
        XCTAssertFalse(app.buttons["スタート"].exists)
        print("[UITEST] safety before-start=shown playing=hidden")
    }

    @MainActor
    func testNoteShowsAgainOnSecondRound() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["forceGame", "debugResult"]
        app.launch()

        // 1 周目は結果画面から。タイトルへ戻り、始め直す。
        let toTitle = app.buttons["タイトルへ"]
        XCTAssertTrue(toTitle.waitForExistence(timeout: 30), "結果画面が出ない")
        XCTAssertFalse(app.staticTexts[note].exists, "結果画面に一言が出ている")
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: toTitle)
        XCTAssertEqual(XCTWaiter.wait(for: [enabled], timeout: 10), .completed, "タイトルへ が押せない")
        toTitle.tap()

        for round in 2 ... 3 {
            let play = app.buttons["あそぶ"]
            XCTAssertTrue(play.waitForExistence(timeout: 10), "\(round) 周目: タイトルに戻らない")
            play.tap()
            XCTAssertTrue(app.staticTexts[note].waitForExistence(timeout: 15), "\(round) 周目: スキャン中に一言が出ない")
            XCTAssertTrue(app.staticTexts["床や壁をゆっくり映してください"].exists, "\(round) 周目: スキャン画面ではない")
            print("[UITEST] safety round=\(round) scanning=shown")
            if round == 2 {
                // Simulator では面が見つからずタイトルへ戻れないので、3 周目はアプリを開き直して確かめる。
                app.terminate()
                app.launchArguments = ["debugTitle"]
                app.launch()
            }
        }
    }
}
