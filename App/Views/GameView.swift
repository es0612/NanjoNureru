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
        // カメラの映像の上では、黒い時計が読めない。遊んでいる間は隠して、部屋だけを見せる
        .statusBarHidden()
        .onChange(of: scenePhase) { _, phase in
            model.setAppActive(phase == .active)
        }
        #if DEBUG
        .onAppear { applyDebugArguments() }
        #endif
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
                previousBest: model.lastResult?.previousBest ?? 0,
                isNewBest: model.lastResult?.isNewBest ?? false,
                rank: model.lastResult?.rank,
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
                photo: photo, areaText: String(format: "%.2f m² 塗った", area),
                subText: Tatami.text(squareMeters: area), title: AppInfo.displayName, hint: AppInfo.storeHint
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

#if DEBUG
extension GameView {
    /// 起動の合図は、起動して最初のゲーム画面にだけ効かせる（タイトルへ戻って始め直した 2 周目は素のまま）。
    private static var debugArgumentsApplied = false

    /// 画面の確認用: Simulator では AR が動かないので、起動の合図でスタートの前（debugReady）・
    /// 結果画面（debugResult）・共有のプレビュー（debugShare）まで進める。
    /// 遊んでいる途中（debugPlaying）で止めることもできる。
    /// debugZero を足すと、1 発も当てずに終わる。debugWide を足すと、3 畳あまり塗った結果にする。
    private func applyDebugArguments() {
        guard !Self.debugArgumentsApplied else { return }
        Self.debugArgumentsApplied = true
        let args = ProcessInfo.processInfo.arguments
        guard args.contains("debugReady") || args.contains("debugPlaying") || args.contains("debugResult") || args.contains("debugShare") else { return }
        model.surfacesChanged(planeCount: 1)
        guard !args.contains("debugReady") else { return }
        model.start()
        for i in 0 ..< (args.contains("debugZero") ? 0 : args.contains("debugWide") ? 184 : 40) {
            model.registerHit(center: [Float(i % 8) * 0.2, 0, Float(i / 8) * 0.2], normal: [0, 1, 0], size: 0.24)
        }
        guard !args.contains("debugPlaying") else {
            model.tick(dt: 28)
            return
        }
        model.tick(dt: 61)
        model.tick(dt: 2)
        guard args.contains("debugShare") else { return }
        let size = CGSize(width: 1206, height: 2622)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let photo = UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            UIColor.darkGray.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
        let area = model.lastResult?.area ?? 0
        shareImage = ShareImage.compose(
            photo: photo, areaText: String(format: "%.2f m² 塗った", area),
            subText: Tatami.text(squareMeters: area), title: AppInfo.displayName, hint: AppInfo.storeHint
        )
    }
}
#endif

struct ARContainer: UIViewRepresentable {
    let controller: PaintARController

    func makeUIView(context: Context) -> ARView {
        controller.makeView()
    }

    func updateUIView(_ uiView: ARView, context: Context) {}
}
