import Foundation

/// 塗った面積を畳の数で言う。
///
/// 1 畳 = 1.62 m²（不動産の広告で使う基準。地域で畳の大きさが違うため、この値に揃える）。
public enum Tatami {
    public static let squareMeters: Float = 1.62

    /// m² を畳の数にする。負の値と、数でない値は 0 にする。
    public static func count(squareMeters area: Float) -> Float {
        guard area.isFinite, area > 0 else { return 0 }
        return area / squareMeters
    }

    /// 画面に出す文字（小数 1 桁）。例: 「約 3.3 畳ぶん」
    public static func text(squareMeters area: Float) -> String {
        "約 \(number(squareMeters: area)) 畳ぶん"
    }

    /// 数だけの文字（小数 1 桁）。画面で数を大きく、「畳」を小さく出すときに使う。例: 「3.3」
    public static func number(squareMeters area: Float) -> String {
        String(format: "%.1f", count(squareMeters: area))
    }
}
