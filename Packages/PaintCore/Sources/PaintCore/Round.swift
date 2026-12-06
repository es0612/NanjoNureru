import Foundation

/// ラウンドの段階。
public enum RoundPhase: Equatable, Sendable {
    case scanning
    case ready
    case playing
    case paused
    case finished
}

/// 1 ラウンド（60 秒）の状態とタイマー。時間は外から `advance(by:)` で渡す。
public struct Round: Equatable, Sendable {
    public static let duration: TimeInterval = 60

    /// これより短い残りは 0 とみなす（1/60 を 3,600 回引くと約 2e-12 秒が残るため）。
    private static let epsilon: TimeInterval = 1e-6

    public private(set) var phase: RoundPhase = .scanning
    public private(set) var remaining: TimeInterval = Round.duration

    public var acceptsHits: Bool { phase == .playing }

    public init() {}

    public mutating func surfaceFound() {
        if phase == .scanning { phase = .ready }
    }

    public mutating func surfacesLost() {
        if phase == .ready || phase == .paused { phase = .scanning }
    }

    public mutating func start() {
        if phase == .ready { phase = .playing }
    }

    public mutating func pause() {
        if phase == .playing { phase = .paused }
    }

    public mutating func resume() {
        if phase == .paused { phase = .playing }
    }

    public mutating func advance(by dt: TimeInterval) {
        guard phase == .playing else { return }
        remaining = max(0, remaining - dt)
        if remaining < Round.epsilon {
            remaining = 0
            phase = .finished
        }
    }

    public mutating func restart() {
        guard phase == .finished else { return }
        remaining = Round.duration
        phase = .ready
    }
}
