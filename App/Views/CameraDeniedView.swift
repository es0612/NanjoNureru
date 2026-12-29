import SwiftUI

/// カメラを許可していないときの説明。
struct CameraDeniedView: View {
    var body: some View {
        MessageScreen(
            symbol: "camera.fill", title: "カメラが使えません",
            text: "部屋を塗るにはカメラが必要です。設定で「\(AppInfo.displayName)」のカメラを許可してください。"
        ) {
            Button("設定を開く") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .buttonStyle(PaintButtonStyle(size: 23))
        }
    }
}

/// 遊べないときの説明の画面。しぶきの上に印をのせ、下に理由と、できることを書く。
struct MessageScreen<Action: View>: View {
    let symbol: String
    let title: String
    let text: String
    @ViewBuilder let action: Action

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                ZStack {
                    SplatShape(seed: 52, drops: 7, bodyRatio: 0.5).fill(Color(hex: AppPalette.pink))
                    Image(systemName: symbol).font(.system(size: 56)).foregroundStyle(.white)
                }
                .frame(width: 168, height: 168)
                .padding(24)
                .accessibilityHidden(true)
                Text(title).font(AppFont.black(26, relativeTo: .title2))
                Text(text)
                action
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Color.ink)
            .padding(32)
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center)
        .background(Color.page.ignoresSafeArea())
    }
}
