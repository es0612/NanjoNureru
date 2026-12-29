import Foundation

/// 塗った面積を「畳を何枚、どこまで塗ったか」の絵にするための数。
public enum TatamiMats {
    /// いつも並べる枚数の下限（少ししか塗れなかったときも、あとどれだけかが見えるように）。
    public static let minimum = 4
    /// 並べる枚数の上限。これより多いときは全部塗れた絵にして、正しい数は文字に任せる。
    public static let maximum = 12
    private static let perRow = 6

    /// 1 枚ごとの塗れた割合（0〜1）。左から順に埋まる。
    public static func fills(squareMeters area: Float) -> [Double] {
        let count = Double(Tatami.count(squareMeters: area))
        // 割り算の誤差で、4 畳ちょうどが 5 枚目に少しこぼれないようにする。
        let needed = Int(min((count - 0.0001).rounded(.up), Double(maximum)))
        let shown = max(minimum, needed)
        return (0 ..< shown).map { index in
            let fill = min(max(count - Double(index), 0), 1)
            return fill > 0.9999 ? 1 : fill
        }
    }

    /// 段の分け方。1 段 6 枚までで、2 段になるときは上の段を同じか 1 枚多くする。
    public static func rows(count: Int) -> [Range<Int>] {
        guard count > 0 else { return [] }
        guard count > perRow else { return [0 ..< count] }
        let first = (count + 1) / 2
        return [0 ..< first, first ..< count]
    }
}
