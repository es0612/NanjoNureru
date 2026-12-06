import UIKit

/// 共有する画像: 撮った写真の下に半透明の帯を敷き、塗った面積とアプリ名を重ねる。
enum ShareImage {
    static func compose(photo: UIImage, areaText: String, title: String) -> UIImage {
        let size = photo.size
        let format = UIGraphicsImageRendererFormat()
        format.scale = photo.scale
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            photo.draw(in: CGRect(origin: .zero, size: size))

            let bandHeight = size.height * 0.14
            let band = CGRect(x: 0, y: size.height - bandHeight, width: size.width, height: bandHeight)
            UIColor.black.withAlphaComponent(0.55).setFill()
            ctx.fill(band)

            let areaFont = UIFont.systemFont(ofSize: bandHeight * 0.36, weight: .heavy)
            let titleFont = UIFont.systemFont(ofSize: bandHeight * 0.18, weight: .bold)
            let center = NSMutableParagraphStyle()
            center.alignment = .center
            let areaAttrs: [NSAttributedString.Key: Any] = [
                .font: areaFont, .foregroundColor: UIColor.white, .paragraphStyle: center,
            ]
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: titleFont, .foregroundColor: UIColor.white.withAlphaComponent(0.85), .paragraphStyle: center,
            ]
            let areaHeight = areaFont.lineHeight
            let titleHeight = titleFont.lineHeight
            let top = band.minY + (bandHeight - areaHeight - titleHeight) / 2
            (areaText as NSString).draw(
                in: CGRect(x: 0, y: top, width: size.width, height: areaHeight), withAttributes: areaAttrs
            )
            (title as NSString).draw(
                in: CGRect(x: 0, y: top + areaHeight, width: size.width, height: titleHeight), withAttributes: titleAttrs
            )
        }
    }
}
