import SwiftUI

/// スキャン中と、平面が見つかった後の「スタート」。
struct ScanOverlay: View {
    let ready: Bool
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            // 歩き回る遊びなので、始める前に一言だけ出す（プレイ中はこの画面ごと消える）。
            Text("まわりの人や物に気をつけて遊んでください")
                .font(.footnote.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.black.opacity(0.5), in: Capsule())
                .foregroundStyle(.white)
            if ready {
                Button("スタート", action: onStart)
                    .font(.title2.bold())
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
            } else {
                Text("床や壁をゆっくり映してください")
                    .padding()
                    .background(.black.opacity(0.5), in: Capsule())
                    .foregroundStyle(.white)
            }
        }
        .padding(.bottom, 48)
    }
}
