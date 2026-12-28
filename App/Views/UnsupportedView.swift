import SwiftUI

/// AR に対応していない端末で出す画面。
struct UnsupportedView: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "camera.metering.unknown")
                .font(.system(size: 56))
            Text("この端末では遊べません")
                .font(.title2.bold())
            Text("カメラで部屋を認識できる iPhone が必要です")
                .font(.body)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }
}
