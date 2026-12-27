import RealityKit
import simd
import Testing
@testable import RoomPaint

struct PaintRenderOptionsTests {
    private let base: ARView.RenderOptions = [.disableHDR]

    @Test func 要らない効果を切りOSの設定は残す() {
        let options = PaintRenderOptions.options(base: base)
        #expect(options.isSuperset(of: PaintRenderOptions.unneeded))
        #expect(options.contains(.disableHDR))
    }

    /// HDR を勝手に切らない（色が変わる恐れがあるため）。
    @Test func HDRには触らない() {
        #expect(!PaintRenderOptions.options(base: []).contains(.disableHDR))
    }
}

struct DebugFlagsTests {
    @Test func 計測用のビルドでは比べる合図と内訳だけが付く() {
        #expect(DebugFlags.has("drawProbe", arguments: [], probeBuild: true))
        #expect(DebugFlags.has("memDetail", arguments: [], probeBuild: true))
        #expect(!DebugFlags.has("autoFire", arguments: [], probeBuild: true))
    }

    @Test func ふだんのビルドは起動の合図だけを見る() {
        #expect(!DebugFlags.has("drawProbe", arguments: [], probeBuild: false))
        #expect(DebugFlags.has("drawProbe", arguments: ["drawProbe"], probeBuild: false))
    }
}

@MainActor
struct SplatDrawingTests {
    @Test func 切り抜きは合成せず切り抜きの線を残す() throws {
        let resources = try SplatResources()
        let material = resources.cutoutMaterial(color: 0, pattern: 0)
        #expect(material.opacityThreshold == 0.5)
        guard case .opaque = material.blending else {
            Issue.record("合成が残っている")
            return
        }
    }

    /// まとめたメッシュは、1 枚ずつ置いた板と同じ範囲を占め、表が同じ向きになる。
    @Test func まとめたメッシュは元の板と同じ場所にある() throws {
        let one = Transform(scale: [0.2, 1, 0.2], rotation: simd_quatf(angle: .pi / 2, axis: [1, 0, 0]), translation: [1, 2, 3])
        let two = Transform(scale: [0.4, 1, 0.4], rotation: simd_quatf(angle: 0, axis: [0, 1, 0]), translation: [-1, 0, 0])
        let bounds = try SplatResources.mergedMesh([one, two]).bounds
        #expect(simd_distance(bounds.min, [-1.2, 0, -0.2]) < 0.001)
        #expect(simd_distance(bounds.max, [1.1, 2.1, 3]) < 0.001)
    }
}
