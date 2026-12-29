import SwiftUI

/// いちばん押してほしいボタン。押すと、下の影の分だけ沈む。
struct PaintButtonStyle: ButtonStyle {
    var size: CGFloat = 26

    func makeBody(configuration: Configuration) -> some View {
        PaintButtonLabel(configuration: configuration, size: size)
    }
}

private struct PaintButtonLabel: View {
    let configuration: ButtonStyleConfiguration
    let size: CGFloat
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        let down: CGFloat = configuration.isPressed ? 4 : 0
        configuration.label
            .font(AppFont.black(size, relativeTo: .title2))
            .multilineTextAlignment(.center)
            .foregroundStyle(Color(hex: AppPalette.onButton))
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: 68)
            .background(Color(hex: AppPalette.button), in: RoundedRectangle(cornerRadius: 34))
            .offset(y: down)
            .background(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 34)
                    .fill(Color(hex: AppPalette.buttonShade))
                    .offset(y: 6)
            }
            .padding(.bottom, 6)
            .opacity(isEnabled ? 1 : 0.7)
            .contentShape(RoundedRectangle(cornerRadius: 34))
    }
}

/// 2 番目のボタン。地の色で塗るか、線だけにする。
struct QuietButtonStyle: ButtonStyle {
    enum Look { case filled, outlined(Color) }
    var look: Look

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 28)
        return configuration.label
            .font(AppFont.black(19, relativeTo: .title3))
            .multilineTextAlignment(.center)
            .foregroundStyle(textColor)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background {
                switch look {
                case .filled: shape.fill(Color.page)
                case let .outlined(color): shape.strokeBorder(color, lineWidth: 3)
                }
            }
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(shape)
    }

    private var textColor: Color {
        switch look {
        case .filled: .ink
        case let .outlined(color): color
        }
    }
}
