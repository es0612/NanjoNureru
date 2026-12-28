import Foundation
import simd

/// 着弾 1 発ぶんの記録。Debug のログに [RPH] の行として残し、Mac で数え直すのに使う。
///
/// 実機の当たり判定がどれだけ揺れるかは、実機でしか分からない。
/// 着弾の位置と向きを残しておけば、数え方を変えるたびに、同じ着弾で比べ直せる。
/// 残すのは数字だけ（画像は含めない）。
public struct HitRecord: Sendable, Equatable {
    /// 面積として数える円の半径は、しぶきの大きさの何倍か。
    public static let countedRadiusPerSize: Float = 0.4
    /// 見えるしぶきの板の一辺は、しぶきの大きさの何倍か。
    /// 1.0 のときは、数える円（半径 0.4）に対して見える芯（板の 0.26）が小さく、
    /// 数えたのに見えない所が 6.3% 残った（2026-12-14 の実機の着弾で計算）。
    /// 1.3 では 1.3% まで減るが、実機でオーナーが「大きすぎる」と答えた。1.15 で 3.0%。
    public static let visualScalePerSize: Float = 1.15
    static let marker = "[RPH]"

    public var lap: Int
    /// 着弾した時点の、残り秒。
    public var remaining: Float
    public var position: SIMD3<Float>
    public var normal: SIMD3<Float>
    public var camera: SIMD3<Float>
    public var size: Float
    /// 見つかった平面には当たらず、推定の平面に当たった。
    public var estimated: Bool
    /// 見た目のしぶきを置いた（同じ所に重なりすぎると置かない）。
    public var placed: Bool

    public init(
        lap: Int, remaining: Float, position: SIMD3<Float>, normal: SIMD3<Float>, camera: SIMD3<Float>,
        size: Float, estimated: Bool, placed: Bool
    ) {
        self.lap = lap
        self.remaining = remaining
        self.position = position
        self.normal = normal
        self.camera = camera
        self.size = size
        self.estimated = estimated
        self.placed = placed
    }

    public var countedRadius: Float { size * Self.countedRadiusPerSize }

    public var logLine: String {
        String(
            format: "%@ lap=%d rem=%.2f x=%.4f y=%.4f z=%.4f nx=%.4f ny=%.4f nz=%.4f cx=%.4f cy=%.4f cz=%.4f size=%.4f est=%d placed=%d",
            Self.marker, lap, remaining, position.x, position.y, position.z, normal.x, normal.y, normal.z,
            camera.x, camera.y, camera.z, size, estimated ? 1 : 0, placed ? 1 : 0
        )
    }

    /// [RPH] の行を読む。別の行・欄が欠けた行・数字でない行は nil。
    public init?(logLine: String) {
        guard let start = logLine.range(of: Self.marker) else { return nil }
        var fields: [Substring: Substring] = [:]
        for part in logLine[start.upperBound...].split(separator: " ") {
            let pair = part.split(separator: "=", maxSplits: 1)
            if pair.count == 2 { fields[pair[0]] = pair[1] }
        }
        func number(_ key: Substring) -> Float? {
            guard let text = fields[key], let value = Float(text), value.isFinite else { return nil }
            return value
        }
        guard let lapText = fields["lap"], let lap = Int(lapText),
              let remaining = number("rem"),
              let x = number("x"), let y = number("y"), let z = number("z"),
              let nx = number("nx"), let ny = number("ny"), let nz = number("nz"),
              let cx = number("cx"), let cy = number("cy"), let cz = number("cz"),
              let size = number("size"),
              let estimated = fields["est"], let placed = fields["placed"]
        else { return nil }
        self.init(
            lap: lap, remaining: remaining, position: [x, y, z], normal: [nx, ny, nz], camera: [cx, cy, cz],
            size: size, estimated: estimated == "1", placed: placed == "1"
        )
    }
}
