import SwiftUI

/// タイトル画面。自己ベストと「あそぶ」。
struct TitleView: View {
    let best: Float
    let onPlay: () -> Void

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            Text(AppInfo.displayName)
                .font(.system(size: 48, weight: .heavy, design: .rounded))
            Text("60 秒で、部屋をどれだけ塗れる？")
                .font(.title3)
            if best > 0 {
                Text(String(format: "ベスト %.2f m²", best))
                    .font(.headline)
                    .monospacedDigit()
            }
            Spacer()
            Button(action: onPlay) {
                Text("あそぶ")
                    .font(.title2.bold())
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal, 40)
            if let url = AppInfo.privacyPolicyURL {
                Link("プライバシーポリシー", destination: url)
                    .font(.footnote)
            }
            Spacer().frame(height: 32)
        }
    }
}
