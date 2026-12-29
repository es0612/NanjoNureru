import XCTest

/// 見た目を確かめるための一時的な撮影（PR に入れる前に消す）
final class DesignCheck: XCTestCase {
    @MainActor func testShoot() {
        continueAfterFailure = true
        let scenes: [(String, [String])] = [
            ("title-first", ["debugTitle", "debugRecords0"]),
            ("title", ["debugTitle", "debugRecordsFull"]),
            ("records", ["debugTitle", "debugRecordsFull", "debugOpenRecords"]),
            ("records-recent", ["debugTitle", "debugRecordsFull", "debugOpenRecords", "debugRecordsRecent"]),
            ("records-empty", ["debugTitle", "debugRecords0", "debugOpenRecords"]),
            ("scan", ["forceGame"]),
            ("ready", ["forceGame", "debugReady"]),
            ("playing", ["forceGame", "debugPlaying", "debugWide"]),
            ("result-best", ["forceGame", "debugRecords1", "debugResult", "debugWide"]),
            ("result", ["forceGame", "debugRecordsFull", "debugResult"]),
            ("result-zero", ["forceGame", "debugRecords0", "debugResult", "debugZero"]),
            ("share", ["forceGame", "debugRecords1", "debugShare", "debugWide"]),
            ("unsupported", []),
        ]
        let size = ProcessInfo.processInfo.environment["TEXT_SIZE"] ?? ""
        for (name, args) in scenes {
            let app = XCUIApplication()
            app.launchArguments = args + (size.isEmpty ? [] : ["-UIPreferredContentSizeCategoryName", size])
            app.launch()
            Thread.sleep(forTimeInterval: 3)
            let allow = XCUIApplication(bundleIdentifier: "com.apple.springboard").buttons["許可"]
            if allow.exists { allow.tap(); Thread.sleep(forTimeInterval: 1) }
            let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            a.name = name
            a.lifetime = .keepAlways
            add(a)
            app.terminate()
        }
    }
}
