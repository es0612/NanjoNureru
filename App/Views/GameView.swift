import RealityKit
import SwiftUI

/// ゲーム画面。AR の上に、照準・残り時間・塗った面積・発射ボタンを重ねる。
/// （タイトル・結果などの画面の流れは Task 6 で足す）
struct GameView: View {
    @State private var model: GameModel
    @State private var controller: PaintARController

    init() {
        let model = GameModel()
        _model = State(initialValue: model)
        _controller = State(initialValue: PaintARController(model: model))
    }

    var body: some View {
        ZStack {
            ARContainer(controller: controller)
                .ignoresSafeArea()

            Image(systemName: "plus.circle")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(model.aimOnSurface ? Color.white : Color.white.opacity(0.35))
                .shadow(radius: 2)

            VStack {
                HStack {
                    Text(String(format: "%.0f", model.round.remaining))
                        .font(.system(size: 40, weight: .heavy, design: .rounded))
                    Spacer()
                    Text(String(format: "%.2f m²", model.area.squareMeters))
                        .font(.system(size: 28, weight: .heavy, design: .rounded))
                }
                .monospacedDigit()
                .foregroundStyle(.white)
                .shadow(radius: 3)
                .padding()
                Spacer()
                bottom
            }
        }
    }

    @ViewBuilder
    private var bottom: some View {
        switch model.round.phase {
        case .scanning:
            Text("床や壁をゆっくり映してください")
                .padding()
                .background(.black.opacity(0.5), in: Capsule())
                .foregroundStyle(.white)
                .padding(.bottom, 40)
        case .ready:
            Button("スタート") { model.start() }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding(.bottom, 40)
        case .playing, .paused:
            Circle()
                .fill(model.isFiring ? Color.pink : Color.orange)
                .frame(width: 96, height: 96)
                .overlay(Text("長押しで発射").font(.caption.bold()).foregroundStyle(.white))
                .shadow(radius: 4)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in if !model.isFiring { model.isFiring = true } }
                        .onEnded { _ in model.isFiring = false }
                )
                .padding(.bottom, 32)
        case .finished:
            Button("もう一回") {
                controller.clearSplats()
                model.restart()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.bottom, 40)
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
