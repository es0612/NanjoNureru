#if DEBUG
import ARKit
import Darwin
import Metal

/// 計測用（起動の合図 memDetail）: 増えたメモリが「何のメモリか」を 1 秒ごとに読む。
///
/// 実機で、画像系のメモリが 1.9GB まで増えた（2026-12-14）。しぶきの枚数・近さ・大きさを
/// 1 つずつ変える計測（WallProbe）では再現せず、消去法では原因に届かなかった。
/// 増えた分が、Metal の確保なのか、どの種類のメモリなのかを、数字で残す。
enum MemoryDetail {
    private static let device = MTLCreateSystemDefaultDevice()
    /// 領域を数えるのは、画面を描くスレッドの外で行う
    /// （最初の作りは、1 秒に 1 回、画面を約 45 ミリ秒止めて、fps を 60 から 55 に下げていた）。
    static let queue = DispatchQueue(label: "rp.memory-detail", qos: .utility)

    /// Metal がこのプロセスのために確保している量（MB）。
    /// RealityKit の確保がここに入るかは未確認（同じ端末の Metal を使うので、入る見込み）。
    static var metalMB: Double {
        Double(device?.currentAllocatedSize ?? 0) / 1_048_576
    }

    /// メモリの種類（VM の札）ごとに、実際に載っている量（MB）を、大きい順に返す。
    /// プロセスに見えている領域だけを数える（GPU の側だけにある分は、ここには出ない）。
    static func residentByTag() -> [(name: String, mb: Double)] {
        var pages: [String: UInt64] = [:]
        var address: vm_address_t = 0
        // 領域の数には上限を付ける（数え終わらないことがあっても、遊びを止めない）。
        for _ in 0 ..< 100_000 {
            // 入れ子の領域（OS のライブラリの共有分）には入らない。数が多く、今回見たいものは入っていない。
            var depth: natural_t = 0
            var size: vm_size_t = 0
            var info = vm_region_submap_info_data_64_t()
            var count = mach_msg_type_number_t(
                MemoryLayout<vm_region_submap_info_data_64_t>.size / MemoryLayout<natural_t>.size
            )
            let kr = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: Int32.self, capacity: Int(count)) {
                    vm_region_recurse_64(mach_task_self_, &address, &size, &depth, $0, &count)
                }
            }
            guard kr == KERN_SUCCESS else { break }
            address += size
            if info.is_submap != 0 { continue }
            pages[name(of: info.user_tag), default: 0] += UInt64(info.pages_resident)
        }
        let pageMB = Double(vm_kernel_page_size) / 1_048_576
        return pages
            .map { (name: $0.key, mb: Double($0.value) * pageMB) }
            .sorted { $0.mb > $1.mb }
    }

    /// ログに出す 1 行。5MB 以上の種類を、大きい順に 8 つまで。
    static func logLine(
        track: String, planes: Int, anchors: Int, features: Int, coaching: Bool, kinds: String, light: String
    ) -> String {
        let start = CFAbsoluteTimeGetCurrent()
        let tags = residentByTag()
            .filter { $0.mb >= 5 }
            .prefix(8)
            .map { String(format: "%@:%.0f", $0.name, $0.mb) }
            .joined(separator: ",")
        let walkMs = (CFAbsoluteTimeGetCurrent() - start) * 1000
        return String(
            format: "[RPM] mtlMB=%.0f track=%@ planes=%d anchors=%d feat=%d coach=%d thermal=%d walkMs=%.1f light=%@ kinds=%@ tags=%@",
            metalMB, track, planes, anchors, features, coaching ? 1 : 0,
            ProcessInfo.processInfo.thermalState.rawValue, walkMs, light, kinds, tags.isEmpty ? "none:0" : tags
        )
    }

    /// アンカーの種類ごとの数。床や壁より多いアンカーが何かを見る（2026-12-27 に、床や壁 28 個に対して 154 個あった）。
    static func kinds(of anchors: [ARAnchor]) -> String {
        guard !anchors.isEmpty else { return "none:0" }
        return Dictionary(grouping: anchors) { String(describing: type(of: $0)) }
            .map { "\($0.key):\($0.value.count)" }
            .sorted()
            .joined(separator: ",")
    }

    static func name(of tracking: ARCamera.TrackingState) -> String {
        switch tracking {
        case .normal: return "normal"
        case .notAvailable: return "none"
        case let .limited(reason):
            switch reason {
            case .initializing: return "limited-init"
            case .excessiveMotion: return "limited-motion"
            case .insufficientFeatures: return "limited-features"
            case .relocalizing: return "limited-reloc"
            @unknown default: return "limited"
            }
        }
    }

    /// 札の番号を、読める名前にする（番号と名前の対応は、SDK の定数から取る）。
    private static func name(of tag: UInt32) -> String {
        switch Int32(bitPattern: tag) {
        case 0: return "untagged"
        case VM_MEMORY_MALLOC, VM_MEMORY_MALLOC_SMALL, VM_MEMORY_MALLOC_LARGE, VM_MEMORY_MALLOC_HUGE,
             VM_MEMORY_MALLOC_TINY, VM_MEMORY_MALLOC_NANO, VM_MEMORY_MALLOC_MEDIUM,
             VM_MEMORY_MALLOC_LARGE_REUSABLE, VM_MEMORY_MALLOC_LARGE_REUSED:
            return "malloc"
        case VM_MEMORY_IOSURFACE: return "iosurface"
        case VM_MEMORY_IOACCELERATOR: return "ioaccel"
        case VM_MEMORY_IOKIT: return "iokit"
        case VM_MEMORY_LAYERKIT: return "coreanimation"
        case VM_MEMORY_CGIMAGE: return "cgimage"
        case VM_MEMORY_IMAGEIO: return "imageio"
        case VM_MEMORY_COREGRAPHICS: return "coregraphics"
        case VM_MEMORY_COREIMAGE: return "coreimage"
        case VM_MEMORY_STACK: return "stack"
        case VM_MEMORY_AUDIO: return "audio"
        default: return "t\(tag)"
        }
    }
}
#endif
