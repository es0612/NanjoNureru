import XCTest

/// 共有シートの「画像を保存」を 2 回続けて押し、2 回とも共有のプレビューに戻れることを確かめる。
/// 写真アプリに入った枚数は、外（scripts/sim-share.sh）で数える。
final class ShareSaveUITests: XCTestCase {
    @MainActor
    func testSaveImageTwice() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["forceGame", "debugShare"]
        app.launch()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")

        for round in 1 ... 2 {
            let share = app.buttons["共有"]
            XCTAssertTrue(share.waitForExistence(timeout: 30), "\(round) 回目: 共有ボタンが出ない")
            share.tap()

            let save = app.descendants(matching: .any)
                .matching(NSPredicate(format: "label == %@ OR label == %@", "画像を保存", "Save Image")).firstMatch
            if !save.waitForExistence(timeout: 15) {
                print("[UITEST] round=\(round) save-not-found\n\(app.debugDescription)")
                XCTFail("\(round) 回目: 共有シートに「画像を保存」が出ない")
            }
            save.tap()

            // 1 回目だけ、写真に足す許可を聞かれる（説明文が出ているかも記録する）。
            let alert = springboard.alerts.firstMatch
            if alert.waitForExistence(timeout: 5) {
                let texts = alert.staticTexts.allElementsBoundByIndex.map(\.label)
                let buttons = alert.buttons.allElementsBoundByIndex.map(\.label)
                print("[UITEST] round=\(round) alert texts=\(texts) buttons=\(buttons)")
                alert.buttons.allElementsBoundByIndex.last?.tap()
            } else {
                print("[UITEST] round=\(round) alert=none")
            }

            // 保存が終わると共有シートが閉じ、プレビューの「共有」がまた押せる。
            let hittable = NSPredicate(format: "exists == true AND hittable == true")
            let back = XCTNSPredicateExpectation(predicate: hittable, object: app.buttons["共有"])
            XCTAssertEqual(XCTWaiter.wait(for: [back], timeout: 20), .completed, "\(round) 回目: プレビューに戻らない")
            print("[UITEST] round=\(round) saved-and-back")
        }
        XCTAssertTrue(app.buttons["閉じる"].isHittable, "プレビューが閉じてしまった")
    }
}
