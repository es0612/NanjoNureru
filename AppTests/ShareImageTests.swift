import Testing
import UIKit
@testable import RoomPaint

@MainActor
struct ShareImageTests {
    private func solid(_ color: UIColor, size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: size, format: format).image { ctx in
            color.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
        }
    }

    /// 画素の RGBA（0〜255）。
    private func pixel(_ image: UIImage, x: Int, y: Int) -> [UInt8] {
        let cg = image.cgImage!
        var data = [UInt8](repeating: 0, count: 4)
        let ctx = CGContext(
            data: &data, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )!
        ctx.draw(cg, in: CGRect(x: -x, y: y - cg.height + 1, width: cg.width, height: cg.height))
        return data
    }

    @Test func composeKeepsPhotoSize() {
        let photo = solid(.red, size: CGSize(width: 500, height: 1000))
        let out = ShareImage.compose(
            photo: photo, areaText: "2.35 m² 塗った", subText: "約 1.5 畳ぶん", title: "なまえ", hint: "App Store で「なまえ」を検索"
        )
        #expect(out.size == CGSize(width: 500, height: 1000))
    }

    /// 畳と帰り道が無くても落ちず、大きさも変わらない。
    @Test func composeWithoutSubTextAndHintKeepsPhotoSize() {
        let photo = solid(.red, size: CGSize(width: 500, height: 1000))
        let out = ShareImage.compose(photo: photo, areaText: "0.00 m² 塗った", subText: nil, title: "なまえ", hint: nil)
        #expect(out.size == CGSize(width: 500, height: 1000))
    }

    /// 帰り道の行は、帯の下のほうに描かれる（無いときと画素が変わる）。
    @Test func hintChangesTheBand() {
        let photo = solid(.red, size: CGSize(width: 500, height: 1000))
        let with = ShareImage.compose(
            photo: photo, areaText: "2.35 m² 塗った", subText: "約 1.5 畳ぶん", title: "なまえ", hint: "App Store で「なまえ」を検索"
        )
        // 畳の行と名前は同じにして、帰り道の行だけを変える（帰り道が描かれなくなったら同じ画像になる）。
        let without = ShareImage.compose(
            photo: photo, areaText: "2.35 m² 塗った", subText: "約 1.5 畳ぶん", title: "なまえ", hint: nil
        )
        #expect(with.pngData() != without.pngData())
    }

    @Test func composeDrawsBand() {
        let photo = solid(.red, size: CGSize(width: 500, height: 1000))
        let out = ShareImage.compose(
            photo: photo, areaText: "2.35 m² 塗った", subText: "約 1.5 畳ぶん", title: "なまえ", hint: "App Store で「なまえ」を検索"
        )
        let scale = Int(out.scale)
        let band = pixel(out, x: 250 * scale, y: 960 * scale)
        let top = pixel(out, x: 250 * scale, y: 100 * scale)
        #expect(top[0] > 240 && top[1] < 15)
        #expect(band != top)
    }

    /// 帯は写真を暗くするだけで、透けない（透けると、送った先の背景の色が出る）。
    @Test func bandDarkensPhotoWithoutTransparency() {
        let photo = solid(.red, size: CGSize(width: 500, height: 1000))
        let out = ShareImage.compose(photo: photo, areaText: "2.35 m² 塗った", subText: nil, title: "なまえ", hint: nil)
        let scale = Int(out.scale)
        // 文字の無い左の端で見る。
        let band = pixel(out, x: 4 * scale, y: 960 * scale)
        #expect(band[3] == 255)
        #expect((90 ... 140).contains(band[0]))
    }
}
