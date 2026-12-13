// アイコンの候補を描く（外の画像生成サービスを使わず、図形だけで描く）。
// 使い方: swift store/icon/draw.swift <出力フォルダ>
// 出るもの: a-tatami.png / b-corner.png / c-timer.png（1024×1024・透明なし）と、
//           compare.png（180・60・29pt 相当を並べた見比べ用。角は iOS と同じ丸みで切る）
//           2 周目（A が選ばれた後）: a2-orange.png / a2-pink.png と compare-a2.png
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
    ctx.saveGState()
    ctx.translateBy(x: S / 2, y: S / 2); ctx.rotate(by: -0.14); ctx.translateBy(x: -S / 2, y: -S / 2)
    ctx.setFillColor(rgb(0x2F5D3A))   // 畳のへり
    ctx.addPath(CGPath(roundedRect: CGRect(x: 252, y: 102, width: 520, height: 820), cornerWidth: 32, cornerHeight: 32, transform: nil)); ctx.fillPath()
    ctx.setFillColor(rgb(0xC4CC72))   // 畳の表
    ctx.fill(CGRect(x: 322, y: 102, width: 380, height: 820))
    ctx.restoreGState()
    ctx.setFillColor(rgb(paint))      // ペンキ
    ctx.addPath(blob(center: CGPoint(x: 590, y: 420), radius: 245, wobble: splat)); ctx.fillPath()
    circle(ctx, 290, 270, 54); circle(ctx, 850, 660, 42); circle(ctx, 400, 160, 28)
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
print("wrote \(icons.count) icons + compare.png + 2 second-round icons + compare-a2.png to \(outDir)")
