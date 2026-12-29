import PaintCore
import SwiftUI

/// 結果画面。AR は後ろで動いたまま（塗った部屋が見える）。塗れた分だけ畳に色が付く。
struct ResultView: View {
    let area: Float
    let best: Float
    /// この回より前のベスト。初めての回は 0 で、出さない。
    let previousBest: Float
    let isNewBest: Bool
    /// 記録一覧での今回の順位。10 位より下なら nil で、出さない。
    let rank: Int?
    /// 終わった瞬間のタップで押されないよう、少しの間ボタンを効かなくする。
    let acceptsInput: Bool
    let onShoot: () -> Void
    let onAgain: () -> Void
    let onTitle: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        ViewThatFits(in: .vertical) {
            content(matsHeight: 150)
            content(matsHeight: 84)
            ScrollView { content(matsHeight: 84) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.ink.opacity(0.4).ignoresSafeArea())
        .disabled(!acceptsInput)
        .sensoryFeedback(trigger: appeared) { _, _ in isNewBest ? .success : nil }
        .onAppear {
            withAnimation(.spring(duration: 0.5, bounce: 0.4)) { appeared = true }
        }
    }

    private func content(matsHeight: CGFloat) -> some View {
        VStack(spacing: 0) {
            Spacer(minLength: 8)
            if isNewBest { newBestBadge }
            card(matsHeight: matsHeight)
            Spacer(minLength: 16)
            buttons
        }
        .padding(.bottom, 16)
        .frame(maxWidth: 520)
        // 余白はスクロールの内側に置く（外側だと、「しん きろく！」のしぶきが枠で切れる）
        .padding(.horizontal, 20)
    }

    private var newBestBadge: some View {
        Text("しん きろく！")
            .font(AppFont.black(28, relativeTo: .title))
            .foregroundStyle(Color.ink)
            .padding(.horizontal, 32)
            .padding(.vertical, 10)
            .background {
                // 両端にしぶきを付けて、ペンキで書いた札に見せる
                ZStack {
                    HStack {
                        SplatShape(seed: 61, bodyRatio: 0.5).frame(width: 96, height: 96)
                        Spacer()
                        SplatShape(seed: 15, bodyRatio: 0.5).frame(width: 84, height: 84)
                    }
                    .padding(.horizontal, -24)
                    Capsule()
                }
                .foregroundStyle(Color(hex: AppPalette.orange))
            }
            .rotationEffect(.degrees(-3))
            .scaleEffect(appeared || reduceMotion ? 1 : 0.4)
            .padding(.top, 16)
            .padding(.bottom, 24)
    }

    private func card(matsHeight: CGFloat) -> some View {
        VStack(spacing: 8) {
            PaintedMats(fills: TatamiMats.fills(squareMeters: area))
                .frame(height: matsHeight)
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(Tatami.number(squareMeters: area))
                    .font(AppFont.black(80, relativeTo: .largeTitle))
                    .monospacedDigit()
                Text("畳ぶん").font(AppFont.black(32, relativeTo: .title))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Tatami.text(squareMeters: area))
            Text(String(format: "%.2f m² を 60 秒で", area))
                .font(.headline)
            if comparison != nil || shownRank != nil {
                DottedLine()
                    .stroke(Color(hex: AppPalette.tatamiLine), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [0.1, 8]))
                    .frame(height: 3)
                    .padding(.vertical, 8)
                if let comparison { line(comparison.name, comparison.value) }
                if let shownRank { line("きろく", "\(shownRank) い") }
            }
        }
        .foregroundStyle(Color.ink)
        .padding(24)
        .frame(maxWidth: .infinity)
        // 影は札の形だけに付ける（全体に付けると、中の文字にも影が乗る）
        .background {
            RoundedRectangle(cornerRadius: 28)
                .fill(Color.page)
                .shadow(color: .black.opacity(0.25), radius: 16, y: 8)
        }
    }

    /// 比べる相手。新記録なら前のベスト、そうでなければ今のベスト。
    private var comparison: (name: String, value: String)? {
        let value = isNewBest ? previousBest : best
        guard value > 0 else { return nil }
        return (isNewBest ? "まえの ベスト" : "ベスト", "\(Tatami.number(squareMeters: value)) 畳")
    }

    /// 1 発も当たらなかった回は、順位を出さない（0.0 畳で「1 い」になるのを避ける）
    private var shownRank: Int? { area > 0 ? rank : nil }

    private func line(_ name: String, _ value: String) -> some View {
        HStack {
            Text(name)
            Spacer()
            Text(value).monospacedDigit()
        }
        .font(AppFont.black(17, relativeTo: .headline))
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        VStack(spacing: 16) {
            Button(action: onShoot) {
                Label("撮る", systemImage: "camera.fill")
            }
            .buttonStyle(PaintButtonStyle(size: 23))
            // 横に並べて 1 行で入らないときは、縦に積む
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 12) { nextButtons }
                VStack(spacing: 12) { nextButtons }
            }
            .buttonStyle(QuietButtonStyle(look: .filled))
        }
    }

    @ViewBuilder
    private var nextButtons: some View {
        Button(action: onAgain) { Text("もう一回").fixedSize() }
        Button(action: onTitle) { Text("タイトルへ").fixedSize() }
    }
}

private struct DottedLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}
