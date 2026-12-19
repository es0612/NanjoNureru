import simd

/// 塗った面積を 5cm のマスで数える。重ね塗りは数えない。
///
/// 3D のマスで数えると、ワールドの軸に対して斜めの壁で面積がずれる（45° で約 55%）。
/// そこで面ごとに、法線の一番大きい成分の軸を落とした 2D の方眼に写し、
/// マスの中心が円の中に入るかで数える。写した分の縮みは重み 1/|n[dom]| で戻す。
///
/// 実機の当たり判定は、毎回、面の向きと位置が少し揺れる（推定の平面では特に）。
/// 揺れのたびに別の面として数えると、同じ所を撃つだけで面積が増え続けた。
/// そこで当たった面を登録し、向きが 10° 以内・距離が 5cm 以内なら同じ面として、
/// 最初に登録した向き・位置・方眼で数える。
///
/// 推定の平面に当たると、同じ所でも向きが大きく違って返る（2026-12-14 の実機: 10cm 以内で最大 80°）。
/// 向きだけで面を分けると、そのたびに新しい面になり、同じ所を何度も数えた。
/// そこで、向きの合う面が無いときは、当たった所がもう塗られているかを見る。
/// 塗られていれば（面から 5cm 以内で、落とした先のマスかその隣が塗り済み）、その面として数える。
public struct PaintedArea: Sendable {
    public static let cellSize: Float = 0.05
    /// 同じ面とみなす向きの差（cos 10°）と、面からの距離。
    static let sameSurfaceCos: Float = 0.9848
    static let sameSurfaceDistance: Float = 0.05

    private struct Surface: Sendable {
        let normal: SIMD3<Float>
        let d: Float
        let dom: Int
    }

    private struct Key: Hashable {
        let surface: Int
        let a: Int32
        let b: Int32
    }

    private var surfaces: [Surface] = []
    private var cells: [Key: Float] = [:]

    public init() {}

    public var squareMeters: Float {
        cells.values.reduce(0, +) * Self.cellSize * Self.cellSize
    }

    /// 登録した面の数（計測用）。同じ所を撃ち続けて増えるなら、同じ所を別の面として数えている。
    public var surfaceCount: Int { surfaces.count }

    public mutating func paintDisc(center: SIMD3<Float>, normal: SIMD3<Float>, radius: Float) {
        let cell = Self.cellSize
        let id = surfaceID(center: center, normal: simd_normalize(normal))
        let s = surfaces[id]
        let n = s.normal
        let m = simd_abs(n)
        let dom = s.dom
        let (i, j) = dom == 0 ? (1, 2) : (dom == 1 ? (0, 2) : (0, 1))
        let d = s.d
        // 登録した面の上に、円の中心を落とす。
        let c = center - n * (simd_dot(n, center) - d)

        let weight = 1 / m[dom]
        let extent = radius / m[dom] + cell
        let a0 = Int32(((c[i] - extent) / cell).rounded(.down))
        let a1 = Int32(((c[i] + extent) / cell).rounded(.up))
        let b0 = Int32(((c[j] - extent) / cell).rounded(.down))
        let b1 = Int32(((c[j] + extent) / cell).rounded(.up))
        let r2 = radius * radius

        for a in a0 ... a1 {
            for b in b0 ... b1 {
                var p = SIMD3<Float>(repeating: 0)
                p[i] = (Float(a) + 0.5) * cell
                p[j] = (Float(b) + 0.5) * cell
                p[dom] = (d - n[i] * p[i] - n[j] * p[j]) / n[dom]
                if simd_distance_squared(p, c) <= r2 {
                    cells[Key(surface: id, a: a, b: b)] = weight
                }
            }
        }
    }

    public mutating func reset() {
        surfaces.removeAll()
        cells.removeAll()
    }

    /// center を面に落とした先のマス（とその隣）が、もう塗られているか。
    private func isPainted(_ id: Int, near center: SIMD3<Float>) -> Bool {
        let s = surfaces[id]
        let (i, j) = s.dom == 0 ? (1, 2) : (s.dom == 1 ? (0, 2) : (0, 1))
        let c = center - s.normal * (simd_dot(s.normal, center) - s.d)
        let a = Int32((c[i] / Self.cellSize).rounded(.down))
        let b = Int32((c[j] / Self.cellSize).rounded(.down))
        for da in Int32(-1) ... 1 {
            for db in Int32(-1) ... 1 where cells[Key(surface: id, a: a + da, b: b + db)] != nil { return true }
        }
        return false
    }

    /// 向きと位置が近い登録済みの面（一番近いもの）を返す。なければ新しく登録する。
    private mutating func surfaceID(center: SIMD3<Float>, normal: SIMD3<Float>) -> Int {
        var best: (id: Int, distance: Float)?
        for (id, s) in surfaces.enumerated() where simd_dot(s.normal, normal) >= Self.sameSurfaceCos {
            let distance = abs(simd_dot(s.normal, center) - s.d)
            if distance <= Self.sameSurfaceDistance, distance < (best?.distance ?? .infinity) {
                best = (id, distance)
            }
        }
        if let best { return best.id }
        // 向きの合う面が無くても、塗り済みの所に当たったのなら、その面として数える。
        var painted: (id: Int, distance: Float)?
        for (id, s) in surfaces.enumerated() {
            let distance = abs(simd_dot(s.normal, center) - s.d)
            if distance <= Self.sameSurfaceDistance, distance < (painted?.distance ?? .infinity), isPainted(id, near: center) {
                painted = (id, distance)
            }
        }
        if let painted { return painted.id }
        let m = simd_abs(normal)
        let dom = m.x >= m.y && m.x >= m.z ? 0 : (m.y >= m.z ? 1 : 2)
        surfaces.append(Surface(normal: normal, d: simd_dot(normal, center), dom: dom))
        return surfaces.count - 1
    }
}
