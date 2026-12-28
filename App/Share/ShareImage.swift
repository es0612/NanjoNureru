import UIKit

/// 共有する画像: 撮った写真の下に半透明の帯を敷き、塗った面積・畳の数・アプリへの帰り道を重ねる。
enum ShareImage {
    /// subText は面積の下の 1 行（畳の数）。hint は帰り道の 1 行で、無ければ title を出す。
    static func compose(photo: UIImage, areaText: String, subText: String?, title: String, hint: String?) -> UIImage {
        let size = photo.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = photo.scale
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            photo.draw(in: CGRect(origin: .zero, size: size))

            let bandHeight = size.height * 0.14
            let band = CGRect(x: 0, y: size.height - bandHeight, width: size.width, height: bandHeight)
            UIColor.black.withAlphaComponent(0.55).setFill()
            // 重ね方を書かないと、写真を置き換えて帯の所だけ透けた画像になる（2026-12-28 の実機）。
            ctx.fill(band, blendMode: .normal)

            let areaFont = UIFont.systemFont(ofSize: bandHeight * 0.32, weight: .heavy)
            let subFont = UIFont.systemFont(ofSize: bandHeight * 0.17, weight: .bold)
            let titleFont = UIFont.systemFont(ofSize: bandHeight * 0.14, weight: .bold)
            let center = NSMutableParagraphStyle()
            center.alignment = .center
            let areaAttrs: [NSAttributedString.Key: Any] = [
                .font: areaFont, .foregroundColor: UIColor.white, .paragraphStyle: center,
            ]
            let subAttrs: [NSAttributedString.Key: Any] = [
                .font: subFont, .foregroundColor: UIColor.white, .paragraphStyle: center,
            ]
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: titleFont, .foregroundColor: UIColor.white.withAlphaComponent(0.85), .paragraphStyle: center,
            ]
            let lines: [(String, [NSAttributedString.Key: Any], CGFloat)] = [
                (areaText, areaAttrs, areaFont.lineHeight),
                (subText ?? "", subAttrs, subText == nil ? 0 : subFont.lineHeight),
                (hint ?? title, titleAttrs, titleFont.lineHeight),
            ]
            var y = band.minY + (bandHeight - lines.reduce(0) { $0 + $1.2 }) / 2
            for (text, attrs, height) in lines where height > 0 {
                (text as NSString).draw(in: CGRect(x: 0, y: y, width: size.width, height: height), withAttributes: attrs)
                y += height
            }
        }
    }
}
