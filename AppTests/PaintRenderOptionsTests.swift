import ARKit
import Foundation
import Metal
import PaintCore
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

@MainActor
struct ShadowlessTests {
    /// 影の画像がしぶきの数だけ積み上がらないよう、しぶきと弾は影なしで置く。
    @Test func 影を落とさず受けもしない() throws {
        let entity = PaintRenderOptions.shadowless(ModelEntity())
        let grounding = try #require(entity.components[GroundingShadowComponent.self])
        #expect(!grounding.castsShadow)
        #expect(!grounding.receivesShadow)
        let light = try #require(entity.components[DynamicLightShadowComponent.self])
        #expect(!light.castsShadow)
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

@MainActor
struct AllocationLogTests {
    /// 差し込んだ後も Metal の確保が普通に使え、大きい画像の確保と解放が 1 行ずつ出る。
    @Test func 大きな画像の確保と解放を書く() async throws {
        var lines: [String] = []
        AllocationLog.install { lines.append($0) }
        let device = try #require(MTLCreateSystemDefaultDevice())
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba16Float, width: 1234, height: 1000, mipmapped: false
        )
        descriptor.storageMode = .private
        autoreleasepool {
            let texture = device.makeTexture(descriptor: descriptor)
            #expect(texture?.width == 1234)
        }
        try await Task.sleep(for: .milliseconds(300))
        let mine = lines.filter { $0.contains("size=1234x1000x1") }
        #expect(mine.contains { $0.contains("[RPA] alloc kind=tex") })
        #expect(mine.contains { $0.contains("[RPA] free kind=tex") })
    }
}

@MainActor
struct RenderScaleTests {
    @Test func AR画面の細かさは上限に収まる() throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let controller = PaintARController(model: GameModel(store: BestScoreStore(defaults: defaults)))
        let view = controller.makeView()
        defer { controller.stop() }
        #expect(view.contentScaleFactor <= PaintRenderOptions.maxScale)
    }
}
