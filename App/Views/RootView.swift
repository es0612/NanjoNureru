import AVFoundation
import PaintCore
import SwiftUI

/// タイトルとゲームの切り替え。「あそぶ」のたびに新しいゲーム（AR）を作る。
struct RootView: View {
    @State private var store = BestScoreStore()
    @State private var playing: Bool
    @State private var session = 0

    init(startInGame: Bool = false) {
        _playing = State(initialValue: startInGame)
    }

    var body: some View {
        if playing {
            GameView(store: store) { playing = false }
                .id(session)
        } else {
            TitleView(best: store.best) {
                session += 1
                playing = true
            }
        }
    }
}
