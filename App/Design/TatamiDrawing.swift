import PaintCore
import SwiftUI

extension GraphicsContext {
    /// 畳 1 枚。縦長なら左右に、横長なら上下にへりを付ける。
    func drawTatami(_ rect: CGRect, edge: CGFloat, lineSpacing: CGFloat) {
        let vertical = rect.height >= rect.width
        fill(Path(rect), with: .color(Color(hex: AppPalette.tatami)))
        var lines = Path()
        let length = vertical ? rect.height : rect.width
        for offset in stride(from: lineSpacing, to: length, by: lineSpacing) {
            if vertical {
                lines.move(to: CGPoint(x: rect.minX, y: rect.minY + offset))
                lines.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + offset))
            } else {
                lines.move(to: CGPoint(x: rect.minX + offset, y: rect.minY))
                lines.addLine(to: CGPoint(x: rect.minX + offset, y: rect.maxY))
            }
        }
        stroke(lines, with: .color(Color(hex: AppPalette.tatamiLine)), lineWidth: 1)
        let edges = vertical
            ? [CGRect(x: rect.minX, y: rect.minY, width: edge, height: rect.height), CGRect(x: rect.maxX - edge, y: rect.minY, width: edge, height: rect.height)]
            : [CGRect(x: rect.minX, y: rect.minY, width: rect.width, height: edge), CGRect(x: rect.minX, y: rect.maxY - edge, width: rect.width, height: edge)]
        for item in edges { fill(Path(item), with: .color(Color(hex: AppPalette.tatamiEdge))) }
    }

    func drawSplat(at center: CGPoint, radius: CGFloat, seed: Int, color: UInt32, drops: Int = 0) {
        var path = Path()
        SplatShape.add(to: &path, center: center, radius: radius, seed: seed, drops: drops)
        fill(path, with: .color(Color(hex: color)))
    }
}

/// 塗れた枚数ぶん色が付いた畳の並び（結果画面の絵）。
struct PaintedMats: View {
    let fills: [Double]

    var body: some View {
        Canvas { context, size in
            let rows = TatamiMats.rows(count: fills.count)
            guard let widest = rows.first?.count, !rows.isEmpty else { return }
            let gap: CGFloat = 10
            let rowHeight = (size.height - gap * CGFloat(rows.count - 1)) / CGFloat(rows.count)
            // 畳は 1:2。高さと幅の、先につかえるほうに合わせる
            let matWidth = min(rowHeight / 2, (size.width - gap * CGFloat(widest - 1)) / CGFloat(widest))
            let matHeight = matWidth * 2
            let top = (size.height - matHeight * CGFloat(rows.count) - gap * CGFloat(rows.count - 1)) / 2
            for (rowIndex, row) in rows.enumerated() {
                let rowWidth = matWidth * CGFloat(row.count) + gap * CGFloat(row.count - 1)
                for (column, index) in row.enumerated() {
                    let rect = CGRect(
                        x: (size.width - rowWidth) / 2 + CGFloat(column) * (matWidth + gap),
                        y: top + CGFloat(rowIndex) * (matHeight + gap),
                        width: matWidth, height: matHeight
                    )
                    drawMat(rect, index: index, in: context)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func drawMat(_ rect: CGRect, index: Int, in context: GraphicsContext) {
        context.drawTatami(rect, edge: rect.width * 0.12, lineSpacing: max(rect.width * 0.08, 3))
        let fill = fills[index]
        guard fill > 0 else { return }
        var clipped = context
        clipped.clip(to: Path(rect))
        let paints = AppPalette.paints
        let base = paints[index % paints.count]
        let level = rect.maxY - rect.height * fill
        if fill >= 1 {
            clipped.fill(Path(rect), with: .color(Color(hex: base)))
            clipped.drawSplat(at: CGPoint(x: rect.minX + rect.width * 0.25, y: rect.minY + rect.height * (index % 2 == 0 ? 0.28 : 0.7)),
                              radius: rect.width * 0.34, seed: index * 5 + 4, color: paints[(index + 1) % paints.count], drops: 4)
            clipped.drawSplat(at: CGPoint(x: rect.minX + rect.width * 0.8, y: rect.minY + rect.height * (index % 2 == 0 ? 0.8 : 0.24)),
                              radius: rect.width * 0.22, seed: index * 3 + 9, color: paints[(index + 3) % paints.count], drops: 3)
        } else {
            // 塗れた高さまで平らに塗り、上の端だけを丸いしぶきでくずす
            let bump = min(rect.width * 0.2, rect.height * fill)
            clipped.fill(Path(CGRect(x: rect.minX, y: level + bump * 0.5, width: rect.width, height: rect.maxY - level)), with: .color(Color(hex: base)))
            for (i, x) in [0.12, 0.5, 0.88].enumerated() {
                clipped.drawSplat(at: CGPoint(x: rect.minX + rect.width * x, y: level + bump), radius: bump, seed: index + i * 3 + 1, color: base)
            }
        }
    }
}
