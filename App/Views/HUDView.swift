import PaintCore
import SwiftUI

/// プレイ中の表示: 照準・残り秒の輪・塗れた畳の数・ペンキのボタン。一時停止中は案内を出す。
struct HUDView: View {
    @Bindable var model: GameModel

    var body: some View {
        ZStack {
            Reticle()
                .stroke(.white, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                .frame(width: 54, height: 54)
                .opacity(model.aimOnSurface ? 1 : 0.35)
                .shadow(color: .black.opacity(0.4), radius: 3)
                .accessibilityHidden(true)

            VStack(spacing: 16) {
                statusBar
                Spacer()
                if model.round.phase == .paused {
                    CameraNote(text: "カメラを部屋に向けてください")
                }
                paintButton
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 8)
        }
        // 遊んでいる間は部屋を見せたいので、上の帯は決まった大きさまでにする
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var statusBar: some View {
        HStack {
            TimeRing(remaining: model.round.remaining)
            Spacer()
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(Tatami.number(squareMeters: model.area.squareMeters))
                    .font(AppFont.black(42, relativeTo: .largeTitle))
                    .monospacedDigit()
                Text("畳").font(AppFont.black(22, relativeTo: .title2))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Tatami.text(squareMeters: model.area.squareMeters))
        }
        .foregroundStyle(Color.ink)
        .padding(.leading, 10)
        .padding(.trailing, 20)
        .padding(.vertical, 8)
        // 影は札の形だけに付ける（全体に付けると、中の文字にも影が乗る）
        .background {
            RoundedRectangle(cornerRadius: 28)
                .fill(Color.page)
                .shadow(color: .black.opacity(0.2), radius: 8, y: 4)
        }
    }

    private var paintButton: some View {
        VStack(spacing: 0) {
            ZStack {
                SplatShape(seed: 52, drops: 7, bodyRatio: 0.5)
                    .fill(Color(hex: model.isFiring ? AppPalette.pink : AppPalette.button))
                    .shadow(color: .black.opacity(0.3), radius: 5, y: 4)
                Image(systemName: "drop.fill")
                    .font(.system(size: 44))
                    .foregroundStyle(.white)
            }
            .frame(width: 124, height: 124)
            .scaleEffect(model.isFiring ? 0.92 : 1)
            .animation(.spring(duration: 0.2), value: model.isFiring)
            .contentShape(Circle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in if !model.isFiring { model.isFiring = true } }
                    .onEnded { _ in model.isFiring = false }
            )
            Text("長押しでぬる")
                .font(AppFont.black(15, relativeTo: .subheadline))
                .foregroundStyle(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 5)
                .background(Color.ink, in: Capsule())
                .allowsHitTesting(false)
        }
    }
}

/// 残り秒。輪が減っていき、まん中に数を出す。残り 10 秒からは数もピンクにする。
private struct TimeRing: View {
    let remaining: TimeInterval

    var body: some View {
        let seconds = Int(remaining.rounded(.up))
        ZStack {
            Circle().stroke(Color(hex: AppPalette.track), lineWidth: 8)
            Circle()
                .trim(from: 0, to: remaining / Round.duration)
                .stroke(Color(hex: AppPalette.pink), style: StrokeStyle(lineWidth: 8, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(seconds)")
                .font(AppFont.fixed(22))
                .monospacedDigit()
                .foregroundStyle(seconds <= 10 ? Color(hex: AppPalette.buttonShade) : Color.ink)
        }
        .frame(width: 52, height: 52)
        .padding(4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("のこり \(seconds) 秒")
    }
}

/// ねらう所の印。
private struct Reticle: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = rect.width * 0.34
        var path = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
        for angle in stride(from: 0.0, to: 2 * Double.pi, by: .pi / 2) {
            path.move(to: CGPoint(x: c.x + cos(angle) * r * 0.75, y: c.y + sin(angle) * r * 0.75))
            path.addLine(to: CGPoint(x: c.x + cos(angle) * rect.width / 2, y: c.y + sin(angle) * rect.width / 2))
        }
        path.move(to: c)
        path.addLine(to: c)
        return path
    }
}

/// カメラの映像の上に出す、短い案内。明るい部屋でも読めるよう、地の色の札にのせる。
struct CameraNote: View {
    let text: String

    var body: some View {
        Text(text)
            .font(AppFont.black(17, relativeTo: .headline))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(Color.page, in: RoundedRectangle(cornerRadius: 24))
    }
}
