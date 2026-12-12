import ARKit
import SwiftUI

@main
struct RoomPaintApp: App {
    /// Simulator でもゲーム画面まで起動確認するための合図（`make sim-smoke` が使う）。
    private let forceGame = ProcessInfo.processInfo.arguments.contains("forceGame")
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
