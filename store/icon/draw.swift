// アイコンの候補を描く（外の画像生成サービスを使わず、図形だけで描く）。
// 使い方: swift store/icon/draw.swift <出力フォルダ>
// 出るもの: a-tatami.png / b-corner.png / c-timer.png（1024×1024・透明なし）と、
//           compare.png（180・60・29pt 相当を並べた見比べ用。角は iOS と同じ丸みで切る）
//           2 周目（A が選ばれた後）: a2-orange.png / a2-pink.png と compare-a2.png
//           3 周目（ピンクが選ばれた後）: 暗い表示用 a2-pink-dark.png（背景は透明）と、
//           色付き用 a2-pink-tinted.png（グレースケール）、見比べ用 compare-a3.png
import AppKit
import CoreGraphics
import Foundation

let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "build/icon"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)

func rgb(_ hex: UInt32) -> CGColor {
    CGColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
}

/// ペンキのかたまり。角度ごとに半径をゆらした、なめらかな閉じた形。
func blob(center: CGPoint, radius: CGFloat, wobble: [(CGFloat, CGFloat, CGFloat)]) -> CGPath {
    let path = CGMutablePath()
    let steps = 360
    for i in 0 ... steps {
        let a = CGFloat(i) / CGFloat(steps) * 2 * .pi
        var r = radius
        for (freq, amp, phase) in wobble { r += radius * amp * sin(freq * a + phase) }
        let p = CGPoint(x: center.x + r * cos(a), y: center.y + r * sin(a))
        if i == 0 { path.move(to: p) } else { path.addLine(to: p) }
    }
    path.closeSubpath()
    return path
}

func circle(_ ctx: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
    ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
}

func makeContext(_ size: Int) -> CGContext {
    CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
}

func save(_ image: CGImage, _ name: String) {
    let rep = NSBitmapImageRep(cgImage: image)
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: outDir + "/" + name))
}

let S: CGFloat = 1024
let splat: [(CGFloat, CGFloat, CGFloat)] = [(3, 0.10, 0.4), (5, 0.07, 1.9), (7, 0.04, 0.8)]

// A: 畳にペンキ（上から見た畳 1 枚に、ペンキがひとかたまり）
func drawA() -> CGImage {
    let ctx = makeContext(Int(S))
    ctx.setFillColor(rgb(0xFFF1CC)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))
    ctx.saveGState()
    ctx.translateBy(x: S / 2, y: S / 2); ctx.rotate(by: -0.14); ctx.translateBy(x: -S / 2, y: -S / 2)
    ctx.setFillColor(rgb(0x2F5D3A))   // 畳のへり
    ctx.addPath(CGPath(roundedRect: CGRect(x: 232, y: 112, width: 560, height: 800), cornerWidth: 36, cornerHeight: 36, transform: nil)); ctx.fillPath()
    ctx.setFillColor(rgb(0xC4CC72))   // 畳の表
    ctx.fill(CGRect(x: 302, y: 112, width: 420, height: 800))
    ctx.restoreGState()
    ctx.setFillColor(rgb(0xFF7A1A))   // ペンキ
    ctx.addPath(blob(center: CGPoint(x: 600, y: 400), radius: 250, wobble: splat)); ctx.fillPath()
    circle(ctx, 300, 250, 52); circle(ctx, 850, 640, 40); circle(ctx, 390, 150, 26)
    return ctx.makeImage()!
}

// A の 2 周目: 畳を少し大きく、縦長に。ペンキの色だけを変えて比べる。
// オレンジは 1 周目と同じ色。ピンクは、ゲームの中で最初に出るペンキと同じ色（SplatResources の 1 色目）。
func drawA2(paint: UInt32) -> CGImage {
    let ctx = makeContext(Int(S))
    ctx.setFillColor(rgb(0xFFF1CC)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))
    drawA2Shapes(ctx, edge: rgb(0x2F5D3A), face: rgb(0xC4CC72), paint: rgb(paint))
    return ctx.makeImage()!
}

/// A の 2 周目の形（畳とペンキ）だけを、渡された色で描く。背景は塗らない。
/// 明るい用・暗い用・色付き用で、形と位置を同じにするために分けた。
func drawA2Shapes(_ ctx: CGContext, edge: CGColor, face: CGColor, paint: CGColor) {
    ctx.saveGState()
    ctx.translateBy(x: S / 2, y: S / 2); ctx.rotate(by: -0.14); ctx.translateBy(x: -S / 2, y: -S / 2)
    ctx.setFillColor(edge)   // 畳のへり
    ctx.addPath(CGPath(roundedRect: CGRect(x: 252, y: 102, width: 520, height: 820), cornerWidth: 32, cornerHeight: 32, transform: nil)); ctx.fillPath()
    ctx.setFillColor(face)   // 畳の表
    ctx.fill(CGRect(x: 322, y: 102, width: 380, height: 820))
    ctx.restoreGState()
    ctx.setFillColor(paint)  // ペンキ
    ctx.addPath(blob(center: CGPoint(x: 590, y: 420), radius: 245, wobble: splat)); ctx.fillPath()
    circle(ctx, 290, 270, 54); circle(ctx, 850, 660, 42); circle(ctx, 400, 160, 28)
}

/// 暗い表示用: 背景を塗らず、透明のままにする（背景は iOS が用意する）。
/// へりは、暗い地に沈まないよう、明るい用より明るい緑にする。
func drawA2Dark(edge: UInt32) -> CGImage {
    let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    drawA2Shapes(ctx, edge: rgb(edge), face: rgb(0xC4CC72), paint: rgb(0xFF338C))
    return ctx.makeImage()!
}

/// 色付き用: グレースケール。明るい所ほど、利用者が選んだ色が濃く乗る。
/// 主役のペンキをいちばん明るく、畳の表を中くらい、へりを暗くする（色をそのままグレーにすると、
/// ペンキが畳より暗くなり、背景がいちばん明るくなるので、部品ごとに濃さを決めた）。
func drawA2Tinted() -> CGImage {
    let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!, bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    func gray(_ v: CGFloat) -> CGColor { CGColor(colorSpace: CGColorSpace(name: CGColorSpace.genericGrayGamma2_2)!, components: [v, 1])! }
    ctx.setFillColor(gray(0)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))
    drawA2Shapes(ctx, edge: gray(0.30), face: gray(0.55), paint: gray(1))
    return ctx.makeImage()!
}

/// 見比べ用の目安: 暗い地（上が明るく下が暗い灰色）に、暗い表示用を重ねる。iOS の実際の地とは違う。
func previewOnDark(_ foreground: CGImage) -> CGImage {
    let ctx = makeContext(Int(S))
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [rgb(0x141414), rgb(0x313131)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: S), options: [])
    ctx.draw(foreground, in: CGRect(x: 0, y: 0, width: S, height: S))
    return ctx.makeImage()!
}

/// 見比べ用の目安: 色付き用のグレーを型にして、暗い地に 1 色を乗せる。iOS の実際の処理とは違う。
func previewTinted(_ grayImage: CGImage, tint: UInt32) -> CGImage {
    let maskCtx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
    maskCtx.draw(grayImage, in: CGRect(x: 0, y: 0, width: S, height: S))
    let ctx = makeContext(Int(S))
    let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!, colors: [rgb(0x141414), rgb(0x313131)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(gradient, start: .zero, end: CGPoint(x: 0, y: S), options: [])
    ctx.clip(to: CGRect(x: 0, y: 0, width: S, height: S), mask: maskCtx.makeImage()!)
    ctx.setFillColor(rgb(tint)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))
    return ctx.makeImage()!
}

// B: 部屋の角（床と 2 枚の壁を、枠なしで画面いっぱいに。床にペンキ）
func drawB() -> CGImage {
    let ctx = makeContext(Int(S))
    let corner = CGPoint(x: 512, y: 560)
    func poly(_ pts: [CGPoint], _ color: UInt32) {
        ctx.setFillColor(rgb(color)); ctx.beginPath(); ctx.addLines(between: pts); ctx.closePath(); ctx.fillPath()
    }
    ctx.setFillColor(rgb(0xFFF6E0)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))                       // 床
    poly([corner, CGPoint(x: 0, y: 800), CGPoint(x: 0, y: 1024), CGPoint(x: 512, y: 1024)], 0x3B4A8C)        // 左の壁
    poly([corner, CGPoint(x: 1024, y: 800), CGPoint(x: 1024, y: 1024), CGPoint(x: 512, y: 1024)], 0x26315F)  // 右の壁
    ctx.setFillColor(rgb(0xFF3D8B))
    ctx.saveGState(); ctx.translateBy(x: 512, y: 330); ctx.scaleBy(x: 1, y: 0.66)
    ctx.addPath(blob(center: .zero, radius: 330, wobble: splat)); ctx.fillPath(); ctx.restoreGState()
    return ctx.makeImage()!
}

// C: 時間の輪（60 秒の残りを表す輪の中に、ペンキ）
func drawC() -> CGImage {
    let ctx = makeContext(Int(S))
    ctx.setFillColor(rgb(0x14B8C4)); ctx.fill(CGRect(x: 0, y: 0, width: S, height: S))
    ctx.setStrokeColor(rgb(0xFFFFFF)); ctx.setLineWidth(96); ctx.setLineCap(.round)
    ctx.addArc(center: CGPoint(x: 512, y: 512), radius: 350, startAngle: .pi / 2, endAngle: .pi, clockwise: true)
    ctx.strokePath()
    ctx.setFillColor(rgb(0xFFE14D))
    ctx.addPath(blob(center: CGPoint(x: 512, y: 512), radius: 190, wobble: splat)); ctx.fillPath()
    return ctx.makeImage()!
}

let icons: [(String, String, CGImage)] = [("a-tatami", "A 畳にペンキ", drawA()), ("b-corner", "B 部屋の角", drawB()), ("c-timer", "C 時間の輪", drawC())]
for (file, _, image) in icons { save(image, file + ".png") }

// 見比べ用: 行 = 候補、列 = 180 / 60 / 29（どれも 2 倍で描く）。左半分は明るい地、右半分は暗い地。
func saveSheet(_ icons: [CGImage], _ name: String) {
    let sizes: [CGFloat] = [180, 60, 29]
    let rowH: CGFloat = 420, W: CGFloat = 1500
    let sheet = CGContext(data: nil, width: Int(W), height: Int(rowH) * icons.count, bitsPerComponent: 8, bytesPerRow: 0,
                          space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    sheet.interpolationQuality = .high
    for (row, icon) in icons.enumerated() {
        let y0 = CGFloat(icons.count - 1 - row) * rowH
        for (half, bg) in [(0, UInt32(0xF2F2F7)), (1, UInt32(0x1C1C1E))] {
            let x0 = CGFloat(half) * W / 2
            sheet.setFillColor(rgb(bg)); sheet.fill(CGRect(x: x0, y: y0, width: W / 2, height: rowH))
            var x = x0 + 40
            for s in sizes {
                let d = s * 2
                let rect = CGRect(x: x, y: y0 + (rowH - d) / 2, width: d, height: d)
                sheet.saveGState()
                sheet.addPath(CGPath(roundedRect: rect, cornerWidth: d * 0.2237, cornerHeight: d * 0.2237, transform: nil)); sheet.clip()
                sheet.draw(icon, in: rect)
                sheet.restoreGState()
                x += d + 40
            }
        }
    }
    save(sheet.makeImage()!, name)
}
saveSheet(icons.map { $0.2 }, "compare.png")

// 2 周目: 上から、1 周目の A・オレンジ・ピンク
let a2Orange = drawA2(paint: 0xFF7A1A), a2Pink = drawA2(paint: 0xFF338C)
save(a2Orange, "a2-orange.png"); save(a2Pink, "a2-pink.png")
saveSheet([icons[0].2, a2Orange, a2Pink], "compare-a2.png")

// 3 周目: 暗い表示用（へりの色を 2 通り）と、色付き用。
// 見比べは上から、明るい用・暗い用（へりは明るい用と同じ）・暗い用（へりを明るく）・色付き（青）・色付き（オレンジ）
let darkSameEdge = drawA2Dark(edge: 0x2F5D3A), darkLightEdge = drawA2Dark(edge: 0x5E9E6C), tinted = drawA2Tinted()
save(darkSameEdge, "a2-pink-dark-same-edge.png"); save(darkLightEdge, "a2-pink-dark.png"); save(tinted, "a2-pink-tinted.png")
saveSheet([a2Pink, previewOnDark(darkSameEdge), previewOnDark(darkLightEdge), previewTinted(tinted, tint: 0x3B82F6), previewTinted(tinted, tint: 0xFF9F0A)], "compare-a3.png")
print("wrote \(icons.count) icons + compare.png + 2 second-round icons + compare-a2.png + dark/tinted icons + compare-a3.png to \(outDir)")
