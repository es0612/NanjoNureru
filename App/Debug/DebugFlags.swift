#if DEBUG
import Foundation

/// 計測用の起動の合図。
enum DebugFlags {
    /// `make device-install PROBE=1` で入れたビルドでは、ホーム画面から開いただけでも、この合図が付いているとみなす
    /// （Mac から起動しなくても、好きなときに遊んでもらえば計測が残るように）。
    static let alwaysOnInProbeBuild: Set<String> = ["fxCompare", "memDetail"]

    static func has(
        _ name: String, arguments: [String] = ProcessInfo.processInfo.arguments, probeBuild: Bool = isProbeBuild
    ) -> Bool {
        arguments.contains(name) || (probeBuild && alwaysOnInProbeBuild.contains(name))
    }

    static var isProbeBuild: Bool {
        #if PLAY_PROBE
        return true
        #else
        return false
        #endif
    }
}
#endif
