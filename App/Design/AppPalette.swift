import SwiftUI

/// 画面の色はここだけで決める。元はアイコン（畳とピンクのペンキ）と、部屋に飛ぶペンキの 4 色。
/// 明るい・暗いの表示で変えない（アイコンと同じ畳の色が、いつも地になる）。
enum AppPalette {
    /// 地。アイコンの背景と同じ
    static let page: UInt32 = 0xFFF1CC
    static let card: UInt32 = 0xFFFFFF
    static let ink: UInt32 = 0x1F3327
    static let inkSoft: UInt32 = 0x4F5F4C
    /// 畳のへり・表・目
    static let tatamiEdge: UInt32 = 0x3F6B4A
    static let tatami: UInt32 = 0xD3D78C
    static let tatamiLine: UInt32 = 0xBCC274
    /// 残り時間の輪の、もう過ぎた分
    static let track: UInt32 = 0xECDCB0
    /// ペンキの 4 色。部屋に飛ぶペンキ（SplatResources.palette）と同じ並び
    static let pink: UInt32 = 0xFF3F8F
    static let cyan: UInt32 = 0x2FC7DD
    static let lime: UInt32 = 0x8FD42A
    static let orange: UInt32 = 0xFFAB1F
    /// 押すボタン。白い文字が読める濃さ
    static let button: UInt32 = 0xE0246F
    static let buttonShade: UInt32 = 0xA91450
    static let onButton: UInt32 = 0xFFFFFF

    static let paints = [pink, cyan, orange, lime]
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    static let page = Color(hex: AppPalette.page)
    static let ink = Color(hex: AppPalette.ink)
    static let inkSoft = Color(hex: AppPalette.inkSoft)
}
