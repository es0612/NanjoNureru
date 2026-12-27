import CoreGraphics
import RealityKit
import UIKit

/// しぶきと弾の形・塗り方。起動時に 1 回だけ作って使い回す
/// （試作では 1 発ごとに作ってメモリが増えた）。
final class SplatResources {
    static let palette: [UIColor] = [
        UIColor(red: 1.00, green: 0.20, blue: 0.55, alpha: 1),
        UIColor(red: 0.20, green: 0.85, blue: 0.95, alpha: 1),
        UIColor(red: 0.65, green: 1.00, blue: 0.20, alpha: 1),
        UIColor(red: 1.00, green: 0.60, blue: 0.10, alpha: 1),
    ]
    static let patternCount = 4

    let splatMesh: MeshResource
    let ballMesh: MeshResource
    /// [色][模様]
    let splatMaterials: [[UnlitMaterial]]
    let ballMaterials: [UnlitMaterial]

    init() throws {
        let textures = try (0 ..< Self.patternCount).map { try SplatPattern.texture(seed: $0) }
        splatMesh = .generatePlane(width: 1, depth: 1)
        ballMesh = .generateSphere(radius: 0.012)
        ballMaterials = Self.palette.map { UnlitMaterial(color: $0) }
        splatMaterials = Self.palette.map { color in
            textures.map { texture in
                var material = UnlitMaterial()
                material.color = .init(tint: color, texture: .init(texture))
                material.blending = .transparent(opacity: .init(scale: 1, texture: .init(texture)))
                material.opacityThreshold = 0.5
                return material
            }
        }
    }

    #if DEBUG
    /// 計測用: 半透明の合成をせず、模様の外を切り抜くだけの塗り方。
    func cutoutMaterial(color: Int, pattern: Int) -> UnlitMaterial {
        var material = splatMaterials[color][pattern]
        // 切り抜きの線（opacityThreshold）は残す。
        material.blending = .opaque
        return material
    }

    /// 計測用: 1m 四方の板を、渡された置き方で並べて 1 つのメッシュにする。
    @MainActor static func mergedMesh(_ transforms: [Transform]) throws -> MeshResource {
        let corners: [SIMD3<Float>] = [[-0.5, 0, 0.5], [0.5, 0, 0.5], [0.5, 0, -0.5], [-0.5, 0, -0.5]]
        let uvs: [SIMD2<Float>] = [[0, 0], [1, 0], [1, 1], [0, 1]]
        var positions: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = []
        var coordinates: [SIMD2<Float>] = [], indices: [UInt32] = []
        for t in transforms {
            let first = UInt32(positions.count)
            positions += corners.map { t.translation + t.rotation.act($0 * t.scale) }
            normals += Array(repeating: t.rotation.act([0, 1, 0]), count: corners.count)
            coordinates += uvs
            indices += [0, 1, 2, 0, 2, 3].map { first + $0 }
        }
        var descriptor = MeshDescriptor(name: "splats")
        descriptor.positions = MeshBuffer(positions)
        descriptor.normals = MeshBuffer(normals)
        descriptor.textureCoordinates = MeshBuffer(coordinates)
        descriptor.primitives = .triangles(indices)
        return try .generate(from: [descriptor])
    }
    #endif
}

/// しぶき模様（白・透明背景）を CoreGraphics で描く。seed ごとに形が変わる。
enum SplatPattern {
    enum Failure: Error { case context, image }

    /// 模様の真ん中の円（芯）の半径は、板の一辺の何倍か。
    static let bodyRatio: CGFloat = 0.26

    static func texture(seed: Int) throws -> TextureResource {
        try TextureResource(image: image(seed: seed), options: .init(semantic: .color))
    }

    static func image(seed: Int) throws -> CGImage {
        let size = 256
        // 掛け算は桁あふれを許す &* にする（試作では * で起動時に落ちた）。
        var rng = XorShift(seed: UInt64(seed + 1) &* 0x9E37_79B9_7F4A_7C15)
        guard let ctx = CGContext(
            data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { throw Failure.context }

        let white = UIColor.white.cgColor
        ctx.setFillColor(white)
        ctx.setStrokeColor(white)
        ctx.setLineCap(.round)
        let c = CGFloat(size) / 2
        let body = CGFloat(size) * bodyRatio
        ctx.fillEllipse(in: CGRect(x: c - body, y: c - body, width: body * 2, height: body * 2))

        for _ in 0 ..< (9 + Int(rng.next() % 6)) {
            let angle = rng.unit() * .pi * 2
            let dist = body * (0.7 + rng.unit() * 0.9)
            let r = CGFloat(size) * (0.04 + rng.unit() * 0.08)
            let x = c + cos(angle) * dist, y = c + sin(angle) * dist
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
            ctx.setLineWidth(r * 0.9)
            ctx.move(to: CGPoint(x: c + cos(angle) * body * 0.6, y: c + sin(angle) * body * 0.6))
            ctx.addLine(to: CGPoint(x: x, y: y))
            ctx.strokePath()
        }
        for _ in 0 ..< 8 {
            let angle = rng.unit() * .pi * 2
            let dist = body * (1.5 + rng.unit() * 0.3)
            let r = CGFloat(size) * (0.012 + rng.unit() * 0.02)
            let x = c + cos(angle) * dist, y = c + sin(angle) * dist
            ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
        }
        guard let image = ctx.makeImage() else { throw Failure.image }
        return image
    }
}

struct XorShift {
    private var state: UInt64
    init(seed: UInt64) { state = seed == 0 ? 1 : seed }

    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }

    mutating func unit() -> CGFloat { CGFloat(next() % 10000) / 10000 }
}
