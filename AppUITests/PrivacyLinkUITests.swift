import XCTest

/// タイトル画面の「プライバシーポリシー」を押すと Safari が前に出ることを、
/// アプリに戻ってもう 1 回押す 2 周目まで確かめる。
final class PrivacyLinkUITests: XCTestCase {
    @MainActor
    func testPrivacyLinkOpensSafariTwice() throws {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["debugTitle"]
        app.launch()
        let safari = XCUIApplication(bundleIdentifier: "com.apple.mobilesafari")
        let link = app.links["プライバシーポリシー"]

        for round in 1 ... 2 {
            XCTAssertTrue(link.waitForExistence(timeout: 30), "\(round) 回目: タイトル画面にリンクが出ていない")
            link.tap()
            XCTAssertTrue(safari.wait(for: .runningForeground, timeout: 20), "\(round) 回目: Safari が前に出ない")
            app.activate()
            XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20), "\(round) 回目: アプリに戻れない")
        }
        print("[UITEST] privacy link opened=2")
    }
}
