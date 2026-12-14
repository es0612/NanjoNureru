import ARKit
import SwiftUI

@main
struct RoomPaintApp: App {
    /// Simulator でもゲーム画面まで起動確認するための合図（`make sim-smoke` が使う）。
    /// 置きっぱなしの自動連射（autoFire）も、タイトルを飛ばしてゲーム画面から始める
    /// （2026-12-14: autoFire だけではタイトルで止まり、実機の確認が 1 往復増えた）。
    /// 作りものの壁の計測（wallProbe）も同じ。
    private let forceGame = ProcessInfo.processInfo.arguments.contains("forceGame")
        || ProcessInfo.processInfo.arguments.contains("autoFire")
        || ProcessInfo.processInfo.arguments.contains("wallProbe")
    /// Simulator でタイトル画面を確かめるための合図（Debug のビルドだけ）。
    #if DEBUG
    private let debugTitle = ProcessInfo.processInfo.arguments.contains("debugTitle")
    #else
    private let debugTitle = false
    #endif

    var body: some Scene {
        WindowGroup {
            if ARWorldTrackingConfiguration.isSupported || forceGame || debugTitle {
                RootView(startInGame: forceGame)
            } else {
                UnsupportedView()
            }
        }
    }
}
