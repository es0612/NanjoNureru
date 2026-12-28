/// 同じ場所に置くしぶきの枚数に上限を付ける（見た目のため。面積の数え方には関係しない）。
///
/// 実機で、同じ所に何百枚も重ねて撃つと fps が下がり続け、メモリが増えて強制終了された。
/// 10cm の立方体ごとに 4 枚までにして、置く板の数に上限を作る。
public struct SplatDensity: Sendable {
    public static let cell: Float = 0.1
    public static let limit = 4

    private var counts: [SIMD3<Int32>: Int] = [:]

    public init() {}

    /// 置いてよければ数えて true。上限に達していれば false。
    @discardableResult
    public mutating func admit(_ position: SIMD3<Float>) -> Bool {
        let key = SIMD3<Int32>((position / Self.cell).rounded(.down))
        let n = counts[key, default: 0]
        guard n < Self.limit else { return false }
        counts[key] = n + 1
        return true
    }

    public mutating func reset() {
        counts.removeAll()
    }
}
