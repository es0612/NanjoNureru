import Testing
@testable import RoomPaint

struct AppInfoTests {
    /// 名前はホーム画面の表示名から読む（空にならない）。
    @Test func displayNameIsNotEmpty() {
        #expect(!AppInfo.displayName.isEmpty)
    }

    /// 仮の名前のままになっていない（名前そのものは project.yml の表示名の 1 か所で決める）。
    @Test func displayNameIsNotThePlaceholder() {
        #expect(AppInfo.displayName != "RoomPaint")
    }

    /// ポリシーのページは https で、公開したページ（privacy-policy.html）を指す。
    @Test func privacyPolicyURLPointsAtThePublishedPage() throws {
        let url = try #require(AppInfo.privacyPolicyURL)
        #expect(url.scheme == "https")
        #expect(url.lastPathComponent == "privacy-policy.html")
    }

    /// 帰り道の 1 行は名前を含み、URL を含まない（公開まで URL は決まらない）。
    @Test func storeHintContainsNameAndNoURL() {
        #expect(AppInfo.storeHint.contains(AppInfo.displayName))
        #expect(!AppInfo.storeHint.contains("http"))
    }

    /// 2 行に分けた名前は、つなげるとホーム画面の名前と同じ。
    @Test func titleLinesMatchTheDisplayName() {
        #expect(AppInfo.titleLines.joined() == AppInfo.displayName)
    }
}
