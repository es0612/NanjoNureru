import RealityKit
import Testing
@testable import RoomPaint

struct PaintRenderOptionsTests {
    private let base: ARView.RenderOptions = [.disableHDR]

    @Test func ふつうの遊びは何周目でも要らない効果を切る() {
        for lap in 0 ... 2 {
            let options = PaintRenderOptions.options(base: base, lap: lap, compare: false)
            #expect(options.isSuperset(of: PaintRenderOptions.unneeded))
            #expect(options.contains(.disableHDR))
        }
    }

    @Test func 比べる起動は1周目だけ切り2周目から前の設定に戻す() {
        #expect(PaintRenderOptions.options(base: base, lap: 0, compare: true).contains(.disableDepthOfField))
        let second = PaintRenderOptions.options(base: base, lap: 1, compare: true)
        #expect(second == [.disableHDR, .disableMotionBlur])
        #expect(PaintRenderOptions.options(base: base, lap: 2, compare: true) == second)
    }

    /// HDR を勝手に切らない（色が変わる恐れがあるため）。
    @Test func HDRには触らない() {
        #expect(!PaintRenderOptions.options(base: [], lap: 0, compare: false).contains(.disableHDR))
    }
}

struct DebugFlagsTests {
    @Test func 計測用のビルドでは比べる合図と内訳だけが付く() {
        #expect(DebugFlags.has("fxCompare", arguments: [], probeBuild: true))
        #expect(DebugFlags.has("memDetail", arguments: [], probeBuild: true))
        #expect(!DebugFlags.has("autoFire", arguments: [], probeBuild: true))
    }

    @Test func ふだんのビルドは起動の合図だけを見る() {
        #expect(!DebugFlags.has("fxCompare", arguments: [], probeBuild: false))
        #expect(DebugFlags.has("fxCompare", arguments: ["fxCompare"], probeBuild: false))
    }
}
