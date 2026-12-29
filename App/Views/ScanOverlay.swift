import SwiftUI

/// スキャン中と、平面が見つかった後の「スタート」。
struct ScanOverlay: View {
    let ready: Bool
    let onStart: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Spacer()
            // 歩き回る遊びなので、始める前に一言だけ出す（プレイ中はこの画面ごと消える）。
            Text("まわりの人や物に気をつけて遊んでください")
                .font(.subheadline.bold())
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.ink.opacity(0.85), in: RoundedRectangle(cornerRadius: 20))
                .foregroundStyle(.white)
            if ready {
                Button("スタート", action: onStart)
                    .buttonStyle(PaintButtonStyle(size: 28))
            } else {
                CameraNote(text: "床や壁をゆっくり映してください")
            }
        }
        .padding(.horizontal, 32)
        .padding(.bottom, 32)
        .frame(maxWidth: 520)
    }
}
