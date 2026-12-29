import CoreText
import SwiftUI

/// 名前・数・ボタンに使う、丸くて太い文字（M PLUS Rounded 1c Black、SIL Open Font License）。
/// iOS の丸い書体は、日本語の文字が丸くならないため入れた。使う文字だけを抜き出してあり、
/// 入っていない文字は OS の書体で出る（作り方は store/font/README.md）。
enum AppFont {
    static let name = "RoundedMplus1c-Black"

    /// Info.plist に書かず、最初に使うときに 1 回だけ登録する。
    static let isRegistered: Bool = {
        guard let url = Bundle.main.url(forResource: "RoundedMplus1c-Black-subset", withExtension: "ttf") else { return false }
        return CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
    }()

    static func black(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        guard isRegistered else { return .system(style, design: .rounded, weight: .black) }
        return .custom(name, size: size, relativeTo: style)
    }

    /// 決まった大きさの絵の中に置く文字（文字の大きさの設定で変えない）
    static func fixed(_ size: CGFloat) -> Font {
        guard isRegistered else { return .system(size: size, weight: .black, design: .rounded) }
        return .custom(name, fixedSize: size)
    }
}
