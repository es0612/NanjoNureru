import ARKit
import AVFoundation
import Combine
import PaintCore
import RealityKit
import UIKit

/// AR セッション・当たり判定・連射・しぶきの配置を受け持つ。数える判断は GameModel に任せる。
final class PaintARController: NSObject, ARSessionDelegate {
    private let model: GameModel
    private var arView: ARView?
    private var resources: SplatResources?
    private let splatRoot = AnchorEntity(world: .zero)
    private var updateSub: Cancellable?

    private let shotsPerSecond = 12.0
    private let spread: CGFloat = 22
    private var fireAccumulator = 0.0
    private var layerOffset: Float = 0
    private var colorIndex = 0
    private var planeIDs = Set<UUID>()
    private var density = SplatDensity()
    private let haptic = UIImpactFeedbackGenerator(style: .light)
    private let sounds = SoundPlayer()
    private var shotCount = 0

    #if DEBUG
    private var frameCount = 0
    private var fpsWindow = 0.0
    /// 計測用: 起動の合図 autoFire で、自動でスタートして撃ち続ける。
    /// 終了の 5 秒後に「もう一回」を押し、3 周したらアプリを閉じる。
    private let autoFire = ProcessInfo.processInfo.arguments.contains("autoFire")
    private var finishedFor = 0.0
    private var autoLap = 1
    private var shots = 0
    private var misses = 0
    /// 計測用: 起動の合図 noSplatsAfterFirstLap で、2 周目からは見た目のしぶきを置かない（数え方と記録はそのまま）。
    /// メモリが「置いたしぶき」で増えるのか、歩き回ること（AR の側）で増えるのかを分けるために使う。
    private let noSplatsAfterFirstLap = ProcessInfo.processInfo.arguments.contains("noSplatsAfterFirstLap")
    /// 計測用: 起動の合図 wallProbe で、カメラの前に作りものの壁を置き、段ごとに 1 つだけ変える（PaintCore の WallProbe）。
    /// 端末は立てかけておくだけでよい。全部の段が終わったらアプリを閉じる。
    private let wallProbe = ProcessInfo.processInfo.arguments.contains("wallProbe")
    private var probeElapsed = 0.0
    private var probeStage = -1
    /// 着弾 1 発ごとの記録（[RPH] の行）。1 秒ぶんをためて、計測の行と一緒に出す。
    private var hitLines: [String] = []
    #endif

    init(model: GameModel) {
        self.model = model
        super.init()
        model.onFinish = { [weak self] in self?.sounds.play(.finish) }
    }

    func makeView() -> ARView {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .denied, .restricted: model.cameraDenied = true
        default: break
        }
        let view = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        arView = view
        view.session.delegate = self
        view.renderOptions.insert(.disableMotionBlur)
        view.scene.addAnchor(splatRoot)

        let coaching = ARCoachingOverlayView()
        coaching.session = view.session
        coaching.goal = .anyPlane
        coaching.activatesAutomatically = true
        #if DEBUG
        // 作りものの壁の計測では、案内の重ね表示を出さない（立てかけたままだと、ずっと出続けるため）。
        if wallProbe { coaching.activatesAutomatically = false }
        #endif
        coaching.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(coaching)

        resources = try? SplatResources()
        updateSub = view.scene.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            self?.tick(dt: event.deltaTime)
        }

        // スキャン中は画面に触らないことが多いので、遊んでいる間は自動ロックしない。
        UIApplication.shared.isIdleTimerDisabled = true

        let config = ARWorldTrackingConfiguration()
        config.planeDetection = [.horizontal, .vertical]
        view.session.run(config)
        return view
    }

    /// タイトルへ戻るとき、AR を止める。
    func stop() {
        updateSub?.cancel()
        updateSub = nil
        arView?.session.pause()
        UIApplication.shared.isIdleTimerDisabled = false
    }

    /// もう一回の前に、置いたしぶきを消す。次のラウンドは色を変える。
    func clearSplats() {
        splatRoot.children.removeAll()
        density.reset()
        layerOffset = 0
        colorIndex += 1
    }

    func snapshot(_ completion: @escaping (UIImage?) -> Void) {
        guard let arView else { return completion(nil) }
        arView.snapshot(saveToHDR: false) { completion($0) }
    }

    // MARK: - 毎フレーム

    private func tick(dt: TimeInterval) {
        logMetrics(dt: dt)
        if driveWallProbe(dt: dt) { return }
        model.tick(dt: dt)
        driveAutoFire(dt: dt)
        updateAim()

        guard model.isFiring, model.round.acceptsHits else {
            fireAccumulator = 0
            return
        }
        haptic.prepare()
        fireAccumulator += dt * shotsPerSecond
        while fireAccumulator >= 1 {
            fireAccumulator -= 1
            fireOne()
        }
    }

    private func updateAim() {
        guard let arView else { return }
        let center = CGPoint(x: arView.bounds.midX, y: arView.bounds.midY)
        let onSurface = hitTest(center) != nil
        if model.aimOnSurface != onSurface { model.aimOnSurface = onSurface }
    }

    // MARK: - 撃つ

    private func fireOne() {
        guard let arView, let resources else { return }
        let b = arView.bounds
        let point = CGPoint(
            x: b.midX + .random(in: -spread ... spread),
            y: b.midY + .random(in: -spread ... spread)
        )
        #if DEBUG
        shots += 1
        #endif
        guard let hit = hitTest(point) else {
            #if DEBUG
            misses += 1
            #endif
            return
        }
        let camera = arView.cameraTransform.translation
        var normal = hit.normal
        if simd_dot(normal, camera - hit.position) < 0 { normal = -normal }

        // 発射の音は 3 発に 1 回だけ（毎発だとうるさい）。
        shotCount += 1
        if shotCount % 3 == 1 { sounds.play(.shot) }

        let color = colorIndex % SplatResources.palette.count
        let ball = ModelEntity(mesh: resources.ballMesh, materials: [resources.ballMaterials[color]])
        let down = arView.cameraTransform.matrix.columns.1
        ball.position = camera - SIMD3(down.x, down.y, down.z) * 0.08
        splatRoot.addChild(ball)

        let duration = max(0.06, Double(simd_distance(camera, hit.position)) / 10.0)
        var target = Transform()
        target.translation = hit.position
        ball.move(to: target, relativeTo: nil, duration: duration, timingFunction: .linear)

        let size = Float.random(in: 0.12 ... 0.24)
        let lap = model.lap
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self, weak ball] in
            ball?.removeFromParent()
            guard let self else { return }
            // 着弾した時点でプレイ中のときだけ数え、しぶきを置く（タイムアップ後・一時停止中は捨てる）。
            guard self.model.registerHit(center: hit.position, normal: normal, size: size, lap: lap) else { return }
            self.haptic.impactOccurred(intensity: 0.4)
            self.sounds.play(.splat)
            // 同じ所に重ねすぎない（面積はもう数えてある）。
            let admitted = self.density.admit(hit.position)
            #if DEBUG
            self.hitLines.append(HitRecord(
                lap: lap, remaining: Float(self.model.round.remaining), position: hit.position, normal: normal,
                camera: camera, size: size, estimated: hit.estimated, placed: admitted
            ).logLine)
            if self.noSplatsAfterFirstLap, lap >= 1 { return }
            #endif
            guard admitted else { return }
            self.placeSplat(at: hit.position, normal: normal, size: size, color: color)
        }
    }

    /// 見つかった平面に当て、なければ推定の平面に当てる（平面のみだと弾の約半分が外れたため）。
    private func hitTest(_ point: CGPoint) -> (position: SIMD3<Float>, normal: SIMD3<Float>, estimated: Bool)? {
        guard let arView else { return nil }
        let onPlane = arView.raycast(from: point, allowing: .existingPlaneGeometry, alignment: .any).first
        guard let r = onPlane ?? arView.raycast(from: point, allowing: .estimatedPlane, alignment: .any).first
        else { return nil }
        let t = r.worldTransform
        return (
            SIMD3(t.columns.3.x, t.columns.3.y, t.columns.3.z),
            simd_normalize(SIMD3(t.columns.1.x, t.columns.1.y, t.columns.1.z)),
            onPlane == nil
        )
    }

    private func placeSplat(at position: SIMD3<Float>, normal: SIMD3<Float>, size: Float, color: Int) {
        guard let resources, let material = resources.splatMaterials[color].randomElement() else { return }
        let splat = ModelEntity(mesh: resources.splatMesh, materials: [material])
        let side = size * HitRecord.visualScalePerSize
        splat.scale = SIMD3(side, 1, side)
        let align = simd_quatf(from: SIMD3<Float>(0, 1, 0), to: normal)
        let twist = simd_quatf(angle: .random(in: 0 ... (2 * .pi)), axis: SIMD3<Float>(0, 1, 0))
        splat.orientation = align * twist
        layerOffset = layerOffset > 0.003 ? 0 : layerOffset + 0.00004
        splat.position = position + normal * (0.003 + layerOffset)
        splatRoot.addChild(splat)
    }

    // MARK: - ARSessionDelegate

    func session(_ session: ARSession, didFailWithError error: Error) {
        if (error as? ARError)?.code == .cameraUnauthorized {
            model.cameraDenied = true
        }
    }

    func session(_ session: ARSession, didAdd anchors: [ARAnchor]) {
        for case let plane as ARPlaneAnchor in anchors { planeIDs.insert(plane.identifier) }
        model.surfacesChanged(planeCount: planeIDs.count)
    }

    func session(_ session: ARSession, didRemove anchors: [ARAnchor]) {
        for case let plane as ARPlaneAnchor in anchors { planeIDs.remove(plane.identifier) }
        model.surfacesChanged(planeCount: planeIDs.count)
    }

    func session(_ session: ARSession, cameraDidChangeTrackingState camera: ARCamera) {
        if case .normal = camera.trackingState {
            model.setTrackingNormal(true)
        } else {
            model.setTrackingNormal(false)
        }
    }

    // MARK: - 計測（Debug のみ）

    private func driveAutoFire(dt: TimeInterval) {
        #if DEBUG
        guard autoFire else { return }
        switch model.round.phase {
        case .ready: model.start()
        case .playing: model.isFiring = true
        case .finished:
            finishedFor += dt
            guard finishedFor > 5 else { return }
            emit("[RP] lap=\(autoLap) done")
            if autoLap >= 3 { exit(0) }
            autoLap += 1
            finishedFor = 0
            clearSplats()
            model.restart()
        default: break
        }
        #endif
    }

    /// 作りものの壁の計測を進める。計測の起動でなければ false（ふつうの遊びに進む）。
    private func driveWallProbe(dt: TimeInterval) -> Bool {
        #if DEBUG
        guard wallProbe else { return false }
        guard let arView, let resources else { return true }
        probeElapsed += dt
        guard let index = WallProbe.stageIndex(at: probeElapsed) else {
            emit("[RPW] done")
            exit(0)
        }
        guard index != probeStage else { return true }
        probeStage = index
        let stage = WallProbe.stages[index]

        // 壁を、今のカメラの正面に、カメラへ向けて置き直す。
        splatRoot.children.removeAll()
        let camera = arView.cameraTransform.matrix
        let right = simd_normalize(SIMD3(camera.columns.0.x, camera.columns.0.y, camera.columns.0.z))
        let up = simd_normalize(SIMD3(camera.columns.1.x, camera.columns.1.y, camera.columns.1.z))
        let back = simd_normalize(SIMD3(camera.columns.2.x, camera.columns.2.y, camera.columns.2.z))
        let center = arView.cameraTransform.translation - back * stage.distance
        let align = simd_quatf(from: SIMD3<Float>(0, 1, 0), to: back)
        for (i, s) in WallProbe.splats(count: stage.count).enumerated() {
            let material = resources.splatMaterials[0][s.pattern % SplatResources.patternCount]
            let splat = ModelEntity(mesh: resources.splatMesh, materials: [material])
            splat.scale = SIMD3(s.size * stage.scale, 1, s.size * stage.scale)
            splat.orientation = align * simd_quatf(angle: s.twist, axis: SIMD3<Float>(0, 1, 0))
            // 遊びと同じように、板を少しずつ浮かせて重ねる。
            splat.position = center + right * s.x + up * s.y + back * (0.003 + Float(i % 75) * 0.00004)
            splatRoot.addChild(splat)
        }
        emit(WallProbe.logLine(index: index, stage: stage))
        if stage.snapshot {
            arView.snapshot(saveToHDR: false) { [weak self] image in
                self?.emit("[RPW] shot \(image == nil ? "failed" : "taken")")
            }
        }
        return true
        #else
        return false
        #endif
    }

    private func logMetrics(dt: TimeInterval) {
        #if DEBUG
        frameCount += 1
        fpsWindow += dt
        guard fpsWindow >= 1 else { return }
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let kr = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        let ok = kr == KERN_SUCCESS
        let footMB = ok ? Double(info.phys_footprint) / 1_048_576 : -1
        // leftMB: OS に止められるまでの残り。gfxMB: 画像系のメモリ（何を含むかは未確認）。
        let leftMB = ok ? Double(info.limit_bytes_remaining) / 1_048_576 : -1
        let gfxMB = ok ? Double(info.ledger_tag_graphics_footprint) / 1_048_576 : -1
        if !hitLines.isEmpty {
            emit(hitLines.joined(separator: "\n"))
            hitLines.removeAll(keepingCapacity: true)
        }
        emit(String(
            format: "[RP] fps=%d splats=%d phase=%@ remaining=%.1f area=%.2f footMB=%.0f shots=%d misses=%d firing=%d placed=%d leftMB=%.0f gfxMB=%.0f surfaces=%d",
            frameCount, model.splatCount, "\(model.round.phase)", model.round.remaining,
            model.area.squareMeters, footMB, shots, misses, model.isFiring ? 1 : 0, splatRoot.children.count,
            leftMB, gfxMB, model.area.surfaceCount
        ))
        frameCount = 0
        fpsWindow = 0
        #endif
    }

    #if DEBUG
    /// 計測の行を、標準出力と端末の中のファイルの両方に出す。
    private func emit(_ line: String) {
        print(line)
        // 端末の中にも残す（Documents/rp-logs/。Mac からは make device-pull で取り出す）。
        MetricsLog.shared.write(line)
    }
    #endif
}
