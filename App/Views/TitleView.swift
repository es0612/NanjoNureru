import PaintCore
import SwiftUI

/// タイトル画面。畳の部屋に大きなペンキ、その上に名前。下に自己ベストと「あそぶ」「きろく」。
struct TitleView: View {
    let best: Float
    let onPlay: () -> Void
    let onRecords: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ViewThatFits(in: .vertical) {
            VStack(spacing: 0) {
                TitleHero().frame(minHeight: 280, idealHeight: 280, maxHeight: .infinity)
                controls
            }
            // 文字を大きくしていて収まらないときは、絵を小さくしてスクロールできるようにする
            ScrollView {
                VStack(spacing: 0) {
                    TitleHero().frame(height: 240)
                    controls
                }
            }
        }
        .foregroundStyle(Color.ink)
        .background(Color.page.ignoresSafeArea())
    }

    private var controls: some View {
        VStack(spacing: 16) {
            // 大きい文字では 1 行に入らないので、言葉の切れ目で折り返す
            Text(typeSize.isAccessibilitySize ? "60 秒で 部屋を\nどれだけ塗れる？" : "60 秒で 部屋をどれだけ塗れる？")
                .font(AppFont.black(18, relativeTo: .headline))
                .multilineTextAlignment(.center)
            if best > 0 {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("ベスト").font(AppFont.black(16, relativeTo: .headline))
                    Text(Tatami.number(squareMeters: best)).font(AppFont.black(26, relativeTo: .title2))
                    Text("畳").font(AppFont.black(16, relativeTo: .headline))
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 6)
                .background(Color(hex: AppPalette.card), in: Capsule())
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("ベスト \(Tatami.number(squareMeters: best)) 畳")
            }
            Button("あそぶ", action: onPlay)
                .buttonStyle(PaintButtonStyle(size: 28))
            Button("きろく", action: onRecords)
                .buttonStyle(QuietButtonStyle(look: .outlined(.ink)))
            if let url = AppInfo.privacyPolicyURL {
                Link("プライバシーポリシー", destination: url)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.inkSoft)
                    .frame(minHeight: 32)
            }
        }
        .padding(.horizontal, 32)
        .padding(.top, 16)
        .padding(.bottom, 8)
        .frame(maxWidth: 520)
        // 絵と高さを分け合うと、大きい文字のときに文が途中で切れる。文とボタンの高さを先に取る
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// 畳の床と、名前をのせた大きなペンキ。上の端まで敷く。
private struct TitleHero: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var landed = false

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let radius = min(size.width * 0.42, size.height * 0.38)
            ZStack {
                Canvas { context, canvas in drawFloor(context, size: canvas) }
                    .ignoresSafeArea(edges: .top)
                SplatShape(seed: 29, bodyRatio: 0.5)
                    .fill(Color(hex: AppPalette.pink))
                    .frame(width: radius * 2, height: radius * 2)
                    .overlay {
                        VStack(spacing: 0) {
                            Text(AppInfo.titleLines[0]).font(AppFont.fixed(radius * 0.42))
                            Text(AppInfo.titleLines[1]).font(AppFont.fixed(radius * 0.34))
                        }
                        .foregroundStyle(.white)
                        .fixedSize()
                    }
                    .scaleEffect(landed || reduceMotion ? 1 : 0.6)
                    .opacity(landed || reduceMotion ? 1 : 0)
            }
            .frame(width: size.width, height: size.height)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(AppInfo.displayName)
        .accessibilityAddTraits(.isHeader)
        .onAppear {
            withAnimation(.spring(duration: 0.45, bounce: 0.35)) { landed = true }
        }
    }

    /// 6 畳間のように、向きを変えて並べた畳と、小さなペンキ。案の画面（幅 393・高さ 528）を元に、枠に合わせて伸ばす。
    private func drawFloor(_ context: GraphicsContext, size: CGSize) {
        let scale = max(size.width / 393, size.height / 528)
        var floor = context
        floor.translateBy(x: (size.width - 393 * scale) / 2, y: 0)
        floor.scaleBy(x: scale, y: scale)
        let mats = [
            CGRect(x: -70, y: -40, width: 196, height: 392), CGRect(x: 130, y: -40, width: 392, height: 196),
            CGRect(x: 130, y: 160, width: 196, height: 392), CGRect(x: 330, y: 160, width: 196, height: 392),
            CGRect(x: -266, y: 356, width: 392, height: 196),
        ]
        for mat in mats { floor.drawTatami(mat, edge: 9, lineSpacing: 5) }

        let w = size.width, h = size.height, unit = min(w, h) / 393
        context.drawSplat(at: CGPoint(x: w * 0.88, y: h * 0.2), radius: 30 * unit, seed: 15, color: AppPalette.orange, drops: 4)
        context.drawSplat(at: CGPoint(x: w * 0.13, y: h * 0.88), radius: 34 * unit, seed: 8, color: AppPalette.cyan, drops: 4)
        context.drawSplat(at: CGPoint(x: w * 0.88, y: h * 0.9), radius: 24 * unit, seed: 21, color: AppPalette.lime, drops: 3)
        context.drawSplat(at: CGPoint(x: w * 0.1, y: h * 0.22), radius: 12 * unit, seed: 3, color: AppPalette.pink)
    }
}

#if DEBUG
#Preview { TitleView(best: 5.35, onPlay: {}, onRecords: {}) }
#endif
