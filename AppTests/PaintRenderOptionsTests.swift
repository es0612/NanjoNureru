import ARKit
import Foundation
import RealityKit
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
    @Test func 計測用のビルドでは内訳の合図だけが付く() {
        #expect(DebugFlags.has("memDetail", arguments: [], probeBuild: true))
        #expect(!DebugFlags.has("autoFire", arguments: [], probeBuild: true))
    }

    @Test func ふだんのビルドは起動の合図だけを見る() {
        #expect(!DebugFlags.has("memDetail", arguments: [], probeBuild: false))
        #expect(DebugFlags.has("memDetail", arguments: ["memDetail"], probeBuild: false))
    }
}

struct ARConfigurationTests {
    @Test func 床と壁だけを探しまわりの光の画像は作らせない() {
        let config = PaintARController.makeConfiguration()
        #expect(config.planeDetection == [.horizontal, .vertical])
        #expect(config.environmentTexturing == .none)
    }
}

struct LightProbeFixTests {
    @Test func 選んだ方法を覚えて次の起動でも使う() throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        #expect(LightProbeFix.current(arguments: [], defaults: defaults) == .asIs)
        #expect(LightProbeFix.current(arguments: ["light=remove"], defaults: defaults) == .remove)
        #expect(LightProbeFix.current(arguments: [], defaults: defaults) == .remove)
        #expect(LightProbeFix.current(arguments: ["light=まちがい"], defaults: defaults) == .remove)
    }
}
