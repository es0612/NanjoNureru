import Testing
@testable import RoomPaint

struct AppInfoTests {
    /// 名前はホーム画面の表示名から読む（空にならない）。
    @Test func displayNameIsNotEmpty() {
        #expect(!AppInfo.displayName.isEmpty)
    }

    /// 帰り道の 1 行は名前を含み、URL を含まない（公開まで URL は決まらない）。
    @Test func storeHintContainsNameAndNoURL() {
        #expect(AppInfo.storeHint.contains(AppInfo.displayName))
        #expect(!AppInfo.storeHint.contains("http"))
    }
}
