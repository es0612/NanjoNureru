import SwiftUI

/// プレイ中の表示: 照準・残り秒・塗った面積・発射ボタン。一時停止中は案内を出す。
struct HUDView: View {
    @Bindable var model: GameModel

    var body: some View {
        ZStack {
            Image(systemName: "plus.circle")
                .font(.system(size: 36, weight: .light))
                .foregroundStyle(model.aimOnSurface ? Color.white : Color.white.opacity(0.35))
                .shadow(radius: 2)

            VStack {
                HStack {
                    Text(String(format: "%.0f", model.round.remaining.rounded(.up)))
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
                if model.round.phase == .paused {
                    Text("カメラを部屋に向けてください")
                        .padding()
                        .background(.black.opacity(0.6), in: Capsule())
                        .foregroundStyle(.white)
                        .padding(.bottom, 24)
                }
                Circle()
                    .fill(model.isFiring ? Color.pink : Color.orange)
                    .frame(width: 96, height: 96)
                    .overlay(Text("長押しでぬる").font(.caption.bold()).foregroundStyle(.white))
                    .shadow(radius: 4)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { _ in if !model.isFiring { model.isFiring = true } }
                            .onEnded { _ in model.isFiring = false }
                    )
                    .padding(.bottom, 32)
            }
        }
    }
}
