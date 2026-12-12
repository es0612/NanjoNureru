import SwiftUI

/// 撮った画像のプレビューと共有ボタン。
struct SharePreviewSheet: View {
    let image: UIImage
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal)
            HStack(spacing: 16) {
                Button("閉じる", action: onClose)
                    .buttonStyle(.bordered)
                ShareLink(
                    item: Image(uiImage: image),
                    preview: SharePreview(AppInfo.displayName, image: Image(uiImage: image))
                ) {
                    Label("共有", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.borderedProminent)
            }
            .controlSize(.large)
        }
        .padding(.vertical, 24)
    }
}
