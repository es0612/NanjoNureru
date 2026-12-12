import Foundation

/// アプリの名前と、プライバシーポリシーの場所。名前はここだけで決める（ホーム画面の表示名と同じ）。
enum AppInfo {
    static var displayName: String {
        let info = Bundle.main
        return (info.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String)
            ?? (info.object(forInfoDictionaryKey: "CFBundleName") as? String)
            ?? ""
    }

    /// ポリシーのページ。置き場所が決まるまでは nil で、リンクを出さない。
    static let privacyPolicyURL: URL? = nil

    /// 共有画像に入れる帰り道。ストアの URL は公開まで決まらないので、名前で探してもらう。
    static var storeHint: String { "App Store で「\(displayName)」を検索" }
}
