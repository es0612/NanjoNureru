import SwiftUI

/// カメラを許可していないときの説明。
struct CameraDeniedView: View {
    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "camera.fill")
                .font(.system(size: 56))
            Text("カメラが使えません")
                .font(.title2.bold())
            Text("部屋を塗るにはカメラが必要です。設定で \(AppInfo.displayName) のカメラを許可してください。")
                .multilineTextAlignment(.center)
            Button("設定を開く") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
        }
        .padding(32)
    }
}
