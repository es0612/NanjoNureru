import SwiftUI

/// 結果画面。AR は後ろで動いたまま（塗った部屋が見える）。
struct ResultView: View {
    let area: Float
    /// 面積を畳で言った 1 行（例: 約 3.3 畳ぶん）。
    let tatamiText: String
    let best: Float
    let isNewBest: Bool
    /// 記録一覧での今回の順位。10 位より下なら nil で、出さない。
    let rank: Int?
    /// 終わった瞬間のタップで押されないよう、少しの間ボタンを効かなくする。
    let acceptsInput: Bool
    let onShoot: () -> Void
    let onAgain: () -> Void
    let onTitle: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            VStack(spacing: 8) {
                if isNewBest {
                    Text("新記録！")
                        .font(.title2.bold())
                        .foregroundStyle(.yellow)
                }
                Text(String(format: "%.2f m²", area))
                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                Text(tatamiText)
                    .font(.title3.bold())
                Text(String(format: "ベスト %.2f m²", best))
                    .font(.headline)
                if let rank {
                    Text("きろく \(rank) い")
                        .font(.headline)
                }
            }
            .monospacedDigit()
            .foregroundStyle(.white)
            .padding(24)
            .background(.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 20))
            Spacer()
            Button(action: onShoot) {
                Label("撮る", systemImage: "camera.fill")
                    .font(.title3.bold())
            }
            .buttonStyle(.borderedProminent)
            .tint(.pink)
            .controlSize(.large)
            HStack(spacing: 16) {
                Button("タイトルへ", action: onTitle)
                    // 明るい壁の上でも読めるよう、濃い地に白い文字にする。
                    .buttonStyle(.borderedProminent)
                    .tint(Color(white: 0.2))
                Button("もう一回", action: onAgain)
                    .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
            .font(.title3.bold())
            .padding(.bottom, 48)
        }
        .disabled(!acceptsInput)
    }
}
