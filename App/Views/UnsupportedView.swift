import SwiftUI

/// AR に対応していない端末で出す画面。
struct UnsupportedView: View {
    var body: some View {
        MessageScreen(
            symbol: "iphone.slash", title: "この端末では遊べません",
            text: "カメラで部屋を認識できる iPhone が必要です"
        ) { EmptyView() }
    }
}
