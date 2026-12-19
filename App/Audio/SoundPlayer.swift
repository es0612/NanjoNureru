import AVFoundation

enum Sound: String, CaseIterable {
    case shot, splat, finish
}

/// 効果音を鳴らす。起動時に音を読み込み、AVAudioEngine のプレーヤーに流すだけにする
/// （AVAudioPlayer の play() は 1 回約 21ms かかり、連射で画面がカクついた）。
/// 音ごとに数個のプレーヤーを回して、連射でも途切れないようにする。
/// セッションは .ambient（消音スイッチと、ほかのアプリの音楽を尊重する）。
final class SoundPlayer {
    private let engine = AVAudioEngine()
    private var buffers: [Sound: AVAudioPCMBuffer] = [:]
    private var pools: [Sound: [AVAudioPlayerNode]] = [:]
    private var next: [Sound: Int] = [:]

    private static let volume: [Sound: Float] = [.shot: 0.7, .splat: 0.6, .finish: 1.0]

    init() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient)
        try? session.setActive(true)
        #if DEBUG
        print("[RP] audio volume=\(session.outputVolume) route=\(session.currentRoute.outputs.map(\.portType.rawValue))")
        #endif

        for sound in Sound.allCases {
            guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav"),
                  let file = try? AVAudioFile(forReading: url),
                  let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
                  (try? file.read(into: buffer)) != nil
            else { continue }
            buffers[sound] = buffer
            let count = sound == .finish ? 1 : 4
            pools[sound] = (0 ..< count).map { _ in
                let node = AVAudioPlayerNode()
                engine.attach(node)
                engine.connect(node, to: engine.mainMixerNode, format: buffer.format)
                node.volume = Self.volume[sound] ?? 1
                return node
            }
        }
        startEngine()
    }

    /// 鳴らし始められたら true。
    @discardableResult
    func play(_ sound: Sound) -> Bool {
        guard let buffer = buffers[sound], let pool = pools[sound], !pool.isEmpty else { return false }
        // 電話などで止まったエンジンは、次に鳴らすときに動かし直す。
        guard engine.isRunning || startEngine() else { return false }
        let index = next[sound, default: 0]
        next[sound] = (index + 1) % pool.count
        let node = pool[index]
        node.scheduleBuffer(buffer, at: nil, options: .interrupts)
        if !node.isPlaying { node.play() }
        return true
    }

    @discardableResult
    private func startEngine() -> Bool {
        do {
            try engine.start()
            return true
        } catch {
            return false
        }
    }
}
