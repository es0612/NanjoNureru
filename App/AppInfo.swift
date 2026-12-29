import Foundation

/// アプリの名前と、プライバシーポリシーの場所。名前はここだけで決める（ホーム画面の表示名と同じ）。
enum AppInfo {
    static var displayName: String {
        let info = Bundle.main
        return (info.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (info.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? ""
    }

    /// タイトル画面で 2 行に分けて大きく出すときの名前。つなげると displayName と同じ（テストで守る）。
    static let titleLines = ["なん畳", "ぬれる？"]

    /// ポリシーのページ（GitHub Pages。2026-12-13 に公開）。nil にすると、タイトル画面のリンクは出ない。
    static let privacyPolicyURL: URL? = URL(string: "https://es0612.github.io/NanjoNureru/privacy-policy.html")

    /// 共有画像に入れる帰り道。ストアの URL は公開まで決まらないので、名前で探してもらう。
    static var storeHint: String { "App Store で「\(displayName)」を検索" }
}
