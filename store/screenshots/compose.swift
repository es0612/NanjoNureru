// ストア用の画像を作る: 無地の背景に一言を置き、その下に実際の画面を縮めて置く。
// 画面の中身は描き変えない（上端を切るか、大きさと角の丸みを変えるだけ）。
//
// 使い方（リポジトリの一番上で）:
//   swift store/screenshots/compose.swift <出力先> <上から切る高さ px> <1 枚目> <2 枚目> <3 枚目> <4 枚目>
// 入力は iPhone のスクリーンショット 4 枚（家の中が写るので git に入れない）。上端を切らないときは 0。
// 出力は 1320x2868 と 1206x2622 の 2 組（sRGB・透明なしの PNG）と、見比べる用の 1 枚（sheet.png）。
import AppKit
import CoreText
import ImageIO
import UniformTypeIdentifiers

struct Shot { let lines: [String]; let red, green, blue: CGFloat }

/// 背景の色は、アプリのペンキの色（App/AR/SplatResources.swift の palette）と同じ値。
let shots = [
    Shot(lines: ["60秒で、", "部屋をぬりまくれ"], red: 1.00, green: 0.20, blue: 0.55),
    Shot(lines: ["床も、", "壁も"], red: 0.20, green: 0.85, blue: 0.95),
    Shot(lines: ["きょうは", "なん畳ぬれた？"], red: 0.65, green: 1.00, blue: 0.20),
    Shot(lines: ["1枚にして、", "送れる"], red: 1.00, green: 0.60, blue: 0.10),
]
let ink: (CGFloat, CGFloat, CGFloat) = (0.08, 0.05, 0.07)
let sizes = [(1320, 2868), (1206, 2622)]
let sRGB = CGColorSpace(name: CGColorSpace.sRGB)!

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func color(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CGColor { CGColor(colorSpace: sRGB, components: [r, g, b, 1])! }

func luminance(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CGFloat {
    func f(_ c: CGFloat) -> CGFloat { c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
    return 0.2126 * f(r) + 0.7152 * f(g) + 0.0722 * f(b)
}

func load(_ path: String) -> CGImage {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil),
          let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else { fail("読めない: \(path)") }
    return image
}

func save(_ image: CGImage, _ url: URL) {
    guard let out = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
        fail("書けない: \(url.path)")
    }
    CGImageDestinationAddImage(out, image, nil)
    guard CGImageDestinationFinalize(out) else { fail("書けない: \(url.path)") }
}

func canvas(_ width: Int, _ height: Int) -> CGContext {
    let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                            space: sRGB, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.interpolationQuality = .high
    return context
}

func compose(_ shot: Shot, screen: CGImage, width: Int, height: Int) -> CGImage {
    let w = CGFloat(width), h = CGFloat(height)
    let context = canvas(width, height)
    context.setFillColor(color(shot.red, shot.green, shot.blue))
    context.fill(CGRect(x: 0, y: 0, width: w, height: h))

    let fontSize = w * 0.108, lineHeight = fontSize * 1.28, top = h * 0.035
    let font = CTFontCreateWithName("HiraginoSans-W8" as CFString, fontSize, nil)
    guard CTFontCopyPostScriptName(font) as String == "HiraginoSans-W8" else { fail("ヒラギノ角ゴ W8 が無い") }
    for (i, text) in shot.lines.enumerated() {
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
            .font: font, .init(kCTForegroundColorAttributeName as String): color(ink.0, ink.1, ink.2),
        ]))
        let box = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        guard box.width < w * 0.92 else { fail("一言が幅に入らない: \(text)") }
        context.textPosition = CGPoint(x: (w - box.width) / 2 - box.minX, y: h - top - lineHeight * CGFloat(i) - fontSize)
        CTLineDraw(line, context)
    }

    let areaTop = top + lineHeight * 2 + h * 0.022, bottom = h * 0.03
    let scale = min((h - areaTop - bottom) / CGFloat(screen.height), w * 0.88 / CGFloat(screen.width))
    let size = CGSize(width: CGFloat(screen.width) * scale, height: CGFloat(screen.height) * scale)
    let frame = CGRect(x: (w - size.width) / 2, y: h - areaTop - size.height, width: size.width, height: size.height)
    context.addPath(CGPath(roundedRect: frame, cornerWidth: w * 0.06, cornerHeight: w * 0.06, transform: nil))
    context.clip()
    context.draw(screen, in: frame)
    return context.makeImage()!
}

let args = CommandLine.arguments
guard args.count == 7, let cut = Int(args[2]), cut >= 0 else {
    fail("使い方: swift store/screenshots/compose.swift <出力先> <上から切る高さ px> <画像 1> <画像 2> <画像 3> <画像 4>")
}
let output = URL(fileURLWithPath: args[1])
let screens = args[3...].map { path -> CGImage in
    let image = load(path)
    guard cut < image.height else { fail("切る高さが画像より大きい") }
    return image.cropping(to: CGRect(x: 0, y: cut, width: image.width, height: image.height - cut))!
}

for (i, shot) in shots.enumerated() {
    let a = luminance(shot.red, shot.green, shot.blue), b = luminance(ink.0, ink.1, ink.2)
    let contrast = (max(a, b) + 0.05) / (min(a, b) + 0.05)
    print(String(format: "%d 枚目の文字と背景のコントラスト: %.1f", i + 1, contrast))
    guard contrast >= 4.5 else { fail("コントラストが 4.5 に届かない") }
}
var preview: [CGImage] = []
for (width, height) in sizes {
    let folder = output.appendingPathComponent("\(width)x\(height)")
    try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    for (i, shot) in shots.enumerated() {
        let image = compose(shot, screen: screens[i], width: width, height: height)
        save(image, folder.appendingPathComponent("\(i + 1).png"))
        if width == sizes[0].0 { preview.append(image) }
    }
}
let gap = 40, cellWidth = 600, cellHeight = cellWidth * sizes[0].1 / sizes[0].0
let sheet = canvas(gap + (cellWidth + gap) * preview.count, cellHeight + gap * 2)
sheet.setFillColor(color(0.95, 0.95, 0.95))
sheet.fill(CGRect(x: 0, y: 0, width: sheet.width, height: sheet.height))
for (i, image) in preview.enumerated() {
    sheet.draw(image, in: CGRect(x: gap + (cellWidth + gap) * i, y: gap, width: cellWidth, height: cellHeight))
}
save(sheet.makeImage()!, output.appendingPathComponent("sheet.png"))
print("できた: \(output.path)")
