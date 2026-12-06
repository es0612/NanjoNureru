import AVFoundation
import PaintCore
import RealityKit
import SwiftUI

/// 1 回の「あそぶ」の間の画面。AR の上に、段階ごとの表示を重ねる。
struct GameView: View {
    let onTitle: () -> Void

    @State private var model: GameModel
    @State private var controller: PaintARController
    @State private var shareImage: UIImage?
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
        .sheet(isPresented: Binding(get: { shareImage != nil }, set: { if !$0 { shareImage = nil } })) {
            if let shareImage {
                SharePreviewSheet(image: shareImage) { self.shareImage = nil }
            }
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
                acceptsInput: model.acceptsResultInput,
                onShoot: shoot,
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

extension GameView {
    /// AR の今の画面を撮り、面積の帯を重ねてプレビューに出す（結果画面の文字やボタンは写らない）。
    private func shoot() {
        let area = model.lastResult?.area ?? model.area.squareMeters
        controller.snapshot { photo in
            guard let photo else { return }
            let composed = ShareImage.compose(
                photo: photo, areaText: String(format: "%.2f m² 塗った", area), title: "RoomPaint"
            )
            #if DEBUG
            // 確認用: Mac に取り出して見られるよう、アプリの書類フォルダにも保存する。
            if let data = composed.pngData(),
               let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
                try? data.write(to: dir.appendingPathComponent("share.png"))
            }
            #endif
            DispatchQueue.main.async { shareImage = composed }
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
