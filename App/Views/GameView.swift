import AVFoundation
import PaintCore
import RealityKit
import SwiftUI

/// 1 回の「あそぶ」の間の画面。AR の上に、段階ごとの表示を重ねる。
struct GameView: View {
    let onTitle: () -> Void

    @State private var model: GameModel
    @State private var controller: PaintARController
    @Environment(\.scenePhase) private var scenePhase

    init(store: BestScoreStore, onTitle: @escaping () -> Void) {
        self.onTitle = onTitle
        let model = GameModel(store: store)
        _model = State(initialValue: model)
        _controller = State(initialValue: PaintARController(model: model))
    }

    var body: some View {
        ZStack {
            if model.cameraDenied {
                CameraDeniedView()
            } else {
                ARContainer(controller: controller)
                    .ignoresSafeArea()
                overlay
            }
        }
        .onChange(of: scenePhase) { _, phase in
            model.setAppActive(phase == .active)
        }
    }

    @ViewBuilder
    private var overlay: some View {
        switch model.round.phase {
        case .scanning, .ready:
            ScanOverlay(ready: model.round.phase == .ready) { model.start() }
        case .playing, .paused:
            HUDView(model: model)
        case .finished:
            ResultView(
                area: model.lastResult?.area ?? model.area.squareMeters,
                best: model.store.best,
                isNewBest: model.lastResult?.isNewBest ?? false,
                onAgain: {
                    controller.clearSplats()
                    model.restart()
                },
                onTitle: {
                    controller.stop()
                    onTitle()
                }
            )
        }
    }
}

struct ARContainer: UIViewRepresentable {
    let controller: PaintARController

    func makeUIView(context: Context) -> ARView {
        controller.makeView()
    }

    func updateUIView(_ uiView: ARView, context: Context) {}
}
