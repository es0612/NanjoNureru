import SwiftUI

/// スキャン中と、平面が見つかった後の「スタート」。
struct ScanOverlay: View {
    let ready: Bool
    let onStart: () -> Void

    var body: some View {
        VStack {
            Spacer()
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
