#if DEBUG
import Metal
import ObjectiveC

/// 計測用（起動の合図 allocLog）: Metal の大きな確保と解放を、1 件ずつ [RPA] の行に残す。
///
/// 画像系のメモリが増える原因を予想して試す方法では、4 回続けて外れた（2026-12-27）。
/// ここでは予想せず、何が（画像・バッファ・まとめた置き場）、どの大きさと形式で、どこから確保されたかを読む。
/// 残すのは大きさと形式だけで、画像の中身は読まない。
enum AllocationLog {
    /// これより小さい確保は書かない（MB）。
    static let minimumMB = 4.0
    /// これ以上の確保には、呼び出し元も書く（MB）。
    static let traceMB = 32.0

    private static let lock = NSLock()
    private static var write: ((String) -> Void)?
    private static var liveMB = 0.0
    private static var heapClasses = Set<ObjectIdentifier>()

    /// AR の画面を作る前に 1 回だけ呼ぶ。write は、どのスレッドから呼ばれてもメインのスレッドで動く。
    static func install(write: @escaping (String) -> Void) {
        lock.lock()
        let first = self.write == nil
        self.write = write
        lock.unlock()
        guard first, let device = MTLCreateSystemDefaultDevice(), let type = object_getClass(device) else { return }
        hookDescriptor(type, "newTextureWithDescriptor:") { record($0, kind: "tex") }
        hookDescriptor(type, "newHeapWithDescriptor:") { object in
            record(object, kind: "heap")
            hookHeap(of: object)
        }
        hookBuffer(type)
        hookOthers(type)
        emit("[RPA] installed device=\(NSStringFromClass(type))")
    }

    /// 1 件ぶんの行。
    static func line(event: String, kind: String, mb: Double, liveMB: Double, detail: String) -> String {
        String(format: "[RPA] %@ kind=%@ mb=%.1f live=%.0f %@", event, kind, mb, liveMB, detail)
    }

    // MARK: - 差し込み

    // new で始まるメソッドは、持ち主の数を 1 つ足して返す。数を変えないよう、生のポインタのまま通す。
    private typealias DescriptorIMP = @convention(c) (AnyObject, Selector, AnyObject) -> UnsafeRawPointer?
    private typealias DescriptorBlock = @convention(block) (AnyObject, AnyObject) -> UnsafeRawPointer?
    private typealias PlacedIMP = @convention(c) (AnyObject, Selector, AnyObject, UInt) -> UnsafeRawPointer?
    private typealias PlacedBlock = @convention(block) (AnyObject, AnyObject, UInt) -> UnsafeRawPointer?
    private typealias BufferIMP = @convention(c) (AnyObject, Selector, UInt, UInt) -> UnsafeRawPointer?
    private typealias BufferBlock = @convention(block) (AnyObject, UInt, UInt) -> UnsafeRawPointer?

    private static func hookDescriptor(_ type: AnyClass, _ name: String, then: @escaping (AnyObject) -> Void) {
        let selector = NSSelectorFromString(name)
        guard let method = class_getInstanceMethod(type, selector) else { return emit("[RPA] missing \(name)") }
        let original = unsafeBitCast(method_getImplementation(method), to: DescriptorIMP.self)
        let block: DescriptorBlock = { target, descriptor in
            let made = original(target, selector, descriptor)
            if let made { then(Unmanaged<AnyObject>.fromOpaque(made).takeUnretainedValue()) }
            return made
        }
        method_setImplementation(method, imp_implementationWithBlock(block))
    }

    private static func hookBuffer(_ type: AnyClass) {
        let selector = NSSelectorFromString("newBufferWithLength:options:")
        guard let method = class_getInstanceMethod(type, selector) else { return emit("[RPA] missing buffer") }
        let original = unsafeBitCast(method_getImplementation(method), to: BufferIMP.self)
        let block: BufferBlock = { target, length, options in
            let made = original(target, selector, length, options)
            if let made { record(Unmanaged<AnyObject>.fromOpaque(made).takeUnretainedValue(), kind: "buf") }
            return made
        }
        method_setImplementation(method, imp_implementationWithBlock(block))
    }

    private typealias BytesIMP = @convention(c) (AnyObject, Selector, UnsafeRawPointer, UInt, UInt) -> UnsafeRawPointer?
    private typealias BytesBlock = @convention(block) (AnyObject, UnsafeRawPointer, UInt, UInt) -> UnsafeRawPointer?
    private typealias NoCopyIMP = @convention(c) (AnyObject, Selector, UnsafeRawPointer, UInt, UInt, AnyObject?) -> UnsafeRawPointer?
    private typealias NoCopyBlock = @convention(block) (AnyObject, UnsafeRawPointer, UInt, UInt, AnyObject?) -> UnsafeRawPointer?
    private typealias SurfaceIMP = @convention(c) (AnyObject, Selector, AnyObject, AnyObject, UInt) -> UnsafeRawPointer?
    private typealias SurfaceBlock = @convention(block) (AnyObject, AnyObject, AnyObject, UInt) -> UnsafeRawPointer?

    private static func object(_ made: UnsafeRawPointer) -> AnyObject {
        Unmanaged<AnyObject>.fromOpaque(made).takeUnretainedValue()
    }

    /// ほかの入口。中で別の入口を呼んでも、record が同じものを 2 回数えない。
    private static func hookOthers(_ type: AnyClass) {
        hookDescriptor(type, "newBufferWithDescriptor:") { record($0, kind: "buf") }
        hookDescriptor(type, "newSharedTextureWithDescriptor:") { record($0, kind: "tex") }
        let bytes = NSSelectorFromString("newBufferWithBytes:length:options:")
        if let method = class_getInstanceMethod(type, bytes) {
            let original = unsafeBitCast(method_getImplementation(method), to: BytesIMP.self)
            let block: BytesBlock = { target, pointer, length, options in
                let made = original(target, bytes, pointer, length, options)
                if let made { record(object(made), kind: "buf") }
                return made
            }
            method_setImplementation(method, imp_implementationWithBlock(block))
        }
        let noCopy = NSSelectorFromString("newBufferWithBytesNoCopy:length:options:deallocator:")
        if let method = class_getInstanceMethod(type, noCopy) {
            let original = unsafeBitCast(method_getImplementation(method), to: NoCopyIMP.self)
            let block: NoCopyBlock = { target, pointer, length, options, done in
                let made = original(target, noCopy, pointer, length, options, done)
                if let made { record(object(made), kind: "nocopy") }
                return made
            }
            method_setImplementation(method, imp_implementationWithBlock(block))
        }
        let surface = NSSelectorFromString("newTextureWithDescriptor:iosurface:plane:")
        if let method = class_getInstanceMethod(type, surface) {
            let original = unsafeBitCast(method_getImplementation(method), to: SurfaceIMP.self)
            let block: SurfaceBlock = { target, descriptor, io, plane in
                let made = original(target, surface, descriptor, io, plane)
                if let made { record(object(made), kind: "iosurf") }
                return made
            }
            method_setImplementation(method, imp_implementationWithBlock(block))
        }
    }

    /// まとめた置き場（heap）の中に作る画像も読む。置き場の種類ごとに 1 回だけ差し込む。
    private static func hookHeap(of heap: AnyObject) {
        guard let type = object_getClass(heap) else { return }
        lock.lock()
        let isNew = heapClasses.insert(ObjectIdentifier(type)).inserted
        lock.unlock()
        guard isNew else { return }
        hookDescriptor(type, "newTextureWithDescriptor:") { record($0, kind: "heaptex", counts: false) }
        let selector = NSSelectorFromString("newTextureWithDescriptor:offset:")
        guard let method = class_getInstanceMethod(type, selector) else { return }
        let original = unsafeBitCast(method_getImplementation(method), to: PlacedIMP.self)
        let block: PlacedBlock = { target, descriptor, offset in
            let made = original(target, selector, descriptor, offset)
            if let made { record(Unmanaged<AnyObject>.fromOpaque(made).takeUnretainedValue(), kind: "heaptex", counts: false) }
            return made
        }
        method_setImplementation(method, imp_implementationWithBlock(block))
    }

    // MARK: - 記録

    /// 解放されたときに 1 行書くための札。確保したものと一緒に消える。
    private final class Token {
        let kind: String, mb: Double, detail: String, counts: Bool
        init(kind: String, mb: Double, detail: String, counts: Bool) {
            (self.kind, self.mb, self.detail, self.counts) = (kind, mb, detail, counts)
        }

        deinit { AllocationLog.note("free", kind: kind, mb: mb, detail: detail, counts: counts) }
    }

    private static var tokenKey: UInt8 = 0

    #if targetEnvironment(simulator)
    private static let simulated = true
    #else
    private static let simulated = false
    #endif

    /// counts が false のものは、置き場の側で数えてあるので、合計には足さない。
    private static func record(_ object: AnyObject, kind: String, counts: Bool = true) {
        guard objc_getAssociatedObject(object, &tokenKey) == nil else { return }
        var bytes = 0
        var detail = ""
        if let texture = object as? MTLTexture {
            bytes = texture.allocatedSize
            // Simulator は大きさを 0 と返すので、1 画素 8 バイトとみなす（実機の memoryless の 0 はそのまま）。
            if simulated {
                bytes = texture.width * texture.height * texture.depth * texture.arrayLength * texture.sampleCount * 8
            }
            detail = "size=\(texture.width)x\(texture.height)x\(texture.depth) array=\(texture.arrayLength)"
                + " type=\(texture.textureType.rawValue) fmt=\(texture.pixelFormat.rawValue)"
                + " samples=\(texture.sampleCount) mips=\(texture.mipmapLevelCount)"
                + " storage=\(texture.storageMode.rawValue) usage=\(texture.usage.rawValue)"
        } else if let heap = object as? MTLHeap {
            bytes = simulated ? heap.size : heap.currentAllocatedSize
            detail = "heapType=\(heap.type.rawValue) storage=\(heap.storageMode.rawValue)"
        } else if let buffer = object as? MTLBuffer {
            bytes = simulated ? buffer.length : buffer.allocatedSize
            detail = "storage=\(buffer.storageMode.rawValue)"
        }
        let mb = Double(bytes) / 1_048_576
        guard mb >= minimumMB else { return }
        objc_setAssociatedObject(
            object, &tokenKey, Token(kind: kind, mb: mb, detail: detail, counts: counts), .OBJC_ASSOCIATION_RETAIN
        )
        note("alloc", kind: kind, mb: mb, detail: detail + (mb >= traceMB ? " from=\(caller())" : ""), counts: counts)
    }

    fileprivate static func note(_ event: String, kind: String, mb: Double, detail: String, counts: Bool) {
        lock.lock()
        if counts { liveMB += event == "alloc" ? mb : -mb }
        let live = liveMB
        lock.unlock()
        emit(line(event: event, kind: kind, mb: mb, liveMB: live, detail: detail))
    }

    /// 呼び出し元（この仕組み自身を除いた 10 段）。空白を詰めて 1 語にする。
    private static func caller() -> String {
        Thread.callStackSymbols.dropFirst(5).prefix(10).map { symbol in
            let parts = symbol.split(separator: " ", omittingEmptySubsequences: true)
            // 実機では関数名の代わりに部品の番号が出るので、位置の数字も残す（同じ番号の部品がある Mac で、名前に戻せる）。
            return parts.count > 5 ? "\(parts[1]):\(parts[3].prefix(90))+\(parts[5])" : String(symbol.prefix(60))
        }.joined(separator: "<")
    }

    private static func emit(_ line: String) {
        DispatchQueue.main.async { write?(line) }
    }
}
#endif
