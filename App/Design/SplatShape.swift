import SwiftUI

/// ペンキのしぶき。丸を 10 個重ねたかたまりと、まわりに飛んだしずく。同じ番号なら、いつも同じ形になる。
struct SplatShape: Shape {
    var seed: Int
    var drops = 0
    /// 枠に対する、かたまりの半径。しずくは枠の外に出てよい
    var bodyRatio: CGFloat = 0.42

    func path(in rect: CGRect) -> Path {
        var path = Path()
        Self.add(to: &path, center: CGPoint(x: rect.midX, y: rect.midY), radius: min(rect.width, rect.height) * bodyRatio, seed: seed, drops: drops)
        return path
    }

    static func add(to path: inout Path, center: CGPoint, radius r: CGFloat, seed: Int, drops: Int) {
        var random = Repeatable(seed: seed)
        func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) {
            path.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: radius * 2, height: radius * 2))
        }
        circle(center.x, center.y, r * 0.8)
        let count = 9
        for i in 0 ..< count {
            let angle = (CGFloat(i) + (random.next() - 0.5) * 0.55) / CGFloat(count) * 2 * .pi
            let size = r * (0.2 + random.next() * 0.17)
            let distance = r * (0.7 + random.next() * 0.24)
            circle(center.x + cos(angle) * distance, center.y + sin(angle) * distance, size)
        }
        for _ in 0 ..< drops {
            let angle = random.next() * 2 * .pi
            let distance = r * (1.24 + random.next() * 0.4)
            let size = r * (0.04 + random.next() * 0.08)
            circle(center.x + cos(angle) * distance, center.y + sin(angle) * distance, size)
        }
    }

    /// いつも同じ並びを返す乱数（絵が描き直しのたびに変わらないように）
    private struct Repeatable {
        private var state: Int
        init(seed: Int) { state = seed * 7919 + 3 }
        mutating func next() -> CGFloat {
            state = (state * 16807) % 2_147_483_647
            return CGFloat(state) / 2_147_483_647
        }
    }
}
