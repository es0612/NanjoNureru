import ARKit
import SwiftUI

@main
struct RoomPaintApp: App {
    /// Simulator でもゲーム画面まで起動確認するための合図（`make sim-smoke` が使う）。
    private let forceGame = ProcessInfo.processInfo.arguments.contains("forceGame")

    var body: some Scene {
        WindowGroup {
            if ARWorldTrackingConfiguration.isSupported || forceGame {
                RootView(startInGame: forceGame)
            } else {
                UnsupportedView()
            }
        }
    }
}
