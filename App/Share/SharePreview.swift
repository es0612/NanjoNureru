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
                .clipShape(RoundedRectangle(cornerRadius: 20))
                .padding(.horizontal)
            HStack(spacing: 12) {
                Button("閉じる", action: onClose)
                    .buttonStyle(QuietButtonStyle(look: .outlined(.ink)))
                ShareLink(
                    item: Image(uiImage: image),
                    preview: SharePreview(AppInfo.displayName, image: Image(uiImage: image))
                ) {
                    Label("共有", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(PaintButtonStyle(size: 20))
            }
            .padding(.horizontal, 20)
        }
        .padding(.vertical, 24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.page.ignoresSafeArea())
    }
}
