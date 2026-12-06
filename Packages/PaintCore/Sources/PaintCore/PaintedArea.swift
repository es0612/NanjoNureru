import simd

/// 塗った面積を 5cm のマスで数える。重ね塗りは数えない。
///
/// 3D のマスで数えると、ワールドの軸に対して斜めの壁で面積がずれる（45° で約 55%）。
/// そこで面の向きごとに、法線の一番大きい成分の軸を落とした 2D の方眼に写し、
/// マスの中心が円の中に入るかで数える。写した分の縮みは重み 1/|n[dom]| で戻す。
public struct PaintedArea: Sendable {
    public static let cellSize: Float = 0.05

    private struct Key: Hashable {
        let surface: SIMD4<Int32>
        let a: Int32
        let b: Int32
    }

    private var cells: [Key: Float] = [:]

    public init() {}

    public var squareMeters: Float {
        cells.values.reduce(0, +) * Self.cellSize * Self.cellSize
    }

    public mutating func paintDisc(center: SIMD3<Float>, normal: SIMD3<Float>, radius: Float) {
        let cell = Self.cellSize
        let n = simd_normalize(normal)
        let m = simd_abs(n)
        let dom = m.x >= m.y && m.x >= m.z ? 0 : (m.y >= m.z ? 1 : 2)
        let (i, j) = dom == 0 ? (1, 2) : (dom == 1 ? (0, 2) : (0, 1))
        let d = simd_dot(n, center)

        // 同じ面（向きと位置）のしぶきが同じ方眼を共有するための鍵。
        let surface = SIMD4<Int32>(
            Int32((n.x * 20).rounded()),
            Int32((n.y * 20).rounded()),
            Int32((n.z * 20).rounded()),
            Int32((d / cell).rounded())
        )
        let weight = 1 / m[dom]
        let extent = radius / m[dom] + cell
        let a0 = Int32(((center[i] - extent) / cell).rounded(.down))
        let a1 = Int32(((center[i] + extent) / cell).rounded(.up))
        let b0 = Int32(((center[j] - extent) / cell).rounded(.down))
        let b1 = Int32(((center[j] + extent) / cell).rounded(.up))
        let r2 = radius * radius

        for a in a0 ... a1 {
            for b in b0 ... b1 {
                var p = SIMD3<Float>(repeating: 0)
                p[i] = (Float(a) + 0.5) * cell
                p[j] = (Float(b) + 0.5) * cell
                p[dom] = (d - n[i] * p[i] - n[j] * p[j]) / n[dom]
                if simd_distance_squared(p, center) <= r2 {
                    cells[Key(surface: surface, a: a, b: b)] = weight
                }
            }
        }
    }

    public mutating func reset() {
        cells.removeAll()
    }
}
