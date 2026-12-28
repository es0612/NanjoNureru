import Foundation

/// 計測用の「作りものの壁」の段取り（Debug の起動の合図 wallProbe が使う）。
///
/// 実機で、近くの壁を塗った周に画像系のメモリが 1.9GB まで増えた（2026-12-14）。
/// 手で遊ぶ回では、枚数・距離・板の大きさ・撮影が一緒に動いて、原因を分けられない。
/// カメラの前に 1m 四方の壁を作り、段ごとに 1 つだけ変えて、メモリと fps を見る。
/// 当たり判定を使わないので、端末は立てかけておくだけでよい。
public enum WallProbe {
    public struct Stage: Equatable, Sendable {
        /// 壁に置くしぶきの枚数。
        public var count: Int
        /// カメラから壁までの距離（m）。
        public var distance: Float
        /// 見える板の一辺は、しぶきの大きさの何倍か。
        public var scale: Float
        /// この段の頭で、共有画像と同じ撮影を 1 回する。
        public var snapshot: Bool
        /// この段の間、壁を左右に揺らす（実機で重くなった場面は、どれもカメラが動いていたため）。
        public var sway: Bool

        public init(count: Int, distance: Float, scale: Float, snapshot: Bool = false, sway: Bool = false) {
            self.count = count
            self.distance = distance
            self.scale = scale
            self.snapshot = snapshot
            self.sway = sway
        }
    }

    /// 1 段の長さ（秒）。
    public static let stageSeconds: Double = 20
    /// 壁の一辺（m）。
    public static let side: Float = 1.0

    /// 前の段から変えるのは 1 つだけ。軽い方から重い方へ並べる
    /// （一度増えたメモリは戻らないことがあるので、どの段で増えたかを読めるようにする）。
    /// 285 枚は、実機で重くなった周に置いていた枚数。400 枚は、上限（10cm に 4 枚）いっぱい。
    public static let stages: [Stage] = [
        Stage(count: 0, distance: 1.2, scale: 1.0),
        Stage(count: 100, distance: 1.2, scale: 1.0),
        Stage(count: 285, distance: 1.2, scale: 1.0),
        Stage(count: 285, distance: 1.2, scale: 1.0, snapshot: true),
        Stage(count: 285, distance: 0.6, scale: 1.0),
        Stage(count: 285, distance: 0.6, scale: HitRecord.visualScalePerSize),
        Stage(count: 285, distance: 0.6, scale: HitRecord.visualScalePerSize, sway: true),
        Stage(count: 285, distance: 0.6, scale: 1.3),
        Stage(count: 400, distance: 0.6, scale: 1.3),
        Stage(count: 400, distance: 0.35, scale: 1.3),
        Stage(count: 0, distance: 0.35, scale: 1.3),
    ]

    /// 始めてからの秒数で、今の段を返す。全部の段が終わったら nil。
    public static func stageIndex(at elapsed: Double) -> Int? {
        let index = Int((max(0, elapsed) / stageSeconds).rounded(.down))
        return index < stages.count ? index : nil
    }

    /// 段が替わるときに、アプリが壁にすること。変えたものだけに触る
    /// （全部を作り直すと、作り直しの重さと、その段で変えたものの重さが混ざる）。
    public struct Step: Equatable, Sendable {
        /// 後ろに足す板の番号。
        public var add: Range<Int>
        /// 板を全部消す。
        public var removeAll: Bool
        /// 今ある板の大きさを変える。
        public var rescale: Bool
        /// 壁を、カメラからの距離に合わせて置き直す。
        public var move: Bool

        public init(add: Range<Int>, removeAll: Bool, rescale: Bool, move: Bool) {
            self.add = add
            self.removeAll = removeAll
            self.rescale = rescale
            self.move = move
        }
    }

    public static func step(from before: Stage?, to after: Stage) -> Step {
        guard let before else {
            return Step(add: 0 ..< after.count, removeAll: false, rescale: false, move: true)
        }
        let shrink = after.count < before.count
        return Step(
            add: shrink ? 0 ..< after.count : before.count ..< after.count,
            removeAll: shrink,
            rescale: before.scale != after.scale,
            move: before.distance != after.distance
        )
    }

    /// 揺らす段で、壁を横にずらす量（m）。2 秒で 1 往復、幅は ±10cm。段の頭では真ん中。
    public static func swayOffset(at secondsIntoStage: Double) -> Float {
        0.1 * Float(sin(2 * Double.pi * secondsIntoStage / 2))
    }

    public struct Splat: Equatable, Sendable {
        /// 壁の中心からの位置（m）。
        public var x: Float
        public var y: Float
        /// しぶきの大きさ（遊びと同じ 0.12〜0.24）。
        public var size: Float
        /// 板の回し方（ラジアン）と、模様の番号。
        public var twist: Float
        public var pattern: Int
    }

    /// 壁に置くしぶき。毎回同じ並びで、枚数を増やすと後ろに足される。
    /// 10cm のマスを順番に回るので、400 枚までは、遊びの上限（10cm に 4 枚）に収まる。
    public static func splats(count: Int) -> [Splat] {
        var rng = FixedRandom(state: 0x5EED)
        let perSide = Int((side / SplatDensity.cell).rounded())
        let cells = perSide * perSide
        return (0 ..< max(0, count)).map { i in
            let cell = i % cells
            // マスの端を避ける（端だと、数字の丸めで隣のマスに入ることがある）。
            let dx = Float.random(in: 0.005 ... 0.095, using: &rng)
            let dy = Float.random(in: 0.005 ... 0.095, using: &rng)
            return Splat(
                x: Float(cell % perSide) * SplatDensity.cell + dx - side / 2,
                y: Float(cell / perSide) * SplatDensity.cell + dy - side / 2,
                size: Float.random(in: 0.12 ... 0.24, using: &rng),
                twist: Float.random(in: 0 ... (2 * .pi), using: &rng),
                pattern: Int.random(in: 0 ..< 4, using: &rng)
            )
        }
    }

    static let marker = "[RPW]"

    /// 段が替わったときにログへ出す行。
    public static func logLine(index: Int, stage: Stage) -> String {
        String(
            format: "\(marker) stage=%d count=%d dist=%.2f scale=%.2f shot=%d sway=%d",
            index, stage.count, stage.distance, stage.scale, stage.snapshot ? 1 : 0, stage.sway ? 1 : 0
        )
    }
}

/// 毎回同じ並びを作るための乱数。
private struct FixedRandom: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
