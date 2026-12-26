#if DEBUG
import Foundation

/// 計測のログ（[RP] の行）を、端末の中のファイルにも残す。Debug のビルドだけ。
///
/// Mac につながずに遊んだ回や、強制終了で終わった回も、後から読めるようにする。
/// 起動ごとに 1 本（`shared`）。新しい `keep` 本だけ残す。保存するのは数字の行だけで、画像は含めない。
final class MetricsLog {
    /// アプリの起動 1 回につき 1 本。ゲーム画面は「あそぶ」のたびに作り直されるので、画面ごとには持たない。
    static let shared = MetricsLog(
        directory: FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("rp-logs")
    )

    /// 開けたファイル。開けなかったら nil（そのときは書き込みを何もしない）。
    let fileURL: URL?
    private let handle: FileHandle?

    private static let prefix = "rp-"
    private static let suffix = ".log"

    /// directory と now を外から渡せる（テスト用）。新しい 1 本を開いてから、古いファイルを消す。
    init(directory: URL, now: Date = Date(), keep: Int = 10) {
        let fm = FileManager.default
        var opened: (URL, FileHandle)?
        do {
            try fm.createDirectory(at: directory, withIntermediateDirectories: true)
            var number = 1
            var url = directory.appendingPathComponent(Self.fileName(for: now, suffix: number))
            while fm.fileExists(atPath: url.path) {
                number += 1
                url = directory.appendingPathComponent(Self.fileName(for: now, suffix: number))
            }
            if fm.createFile(atPath: url.path, contents: nil) {
                opened = try (url, FileHandle(forWritingTo: url))
            }
        } catch {
            opened = nil
        }
        fileURL = opened?.0
        handle = opened?.1
        guard let current = opened?.0.lastPathComponent else { return }
        Self.prune(directory: directory, keep: keep, current: current)
    }

    deinit { try? handle?.close() }

    /// 1 行足す。失敗しても何も起こさない（遊びを止めない）。
    func write(_ line: String) {
        try? handle?.write(contentsOf: Data((line + "\n").utf8))
    }

    /// 例: rp-20261213-083000.log。同じ秒の 2 本目からは rp-20261213-083000-2.log。
    static func fileName(for date: Date, suffix number: Int) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let stamp = formatter.string(from: date)
        return prefix + stamp + (number > 1 ? "-\(number)" : "") + suffix
    }

    /// 名前から（時刻, 何本目）を読む。ログの名前でなければ nil。
    private static func order(of name: String) -> (String, Int)? {
        guard name.hasPrefix(prefix), name.hasSuffix(suffix) else { return nil }
        let parts = name.dropFirst(prefix.count).dropLast(suffix.count).split(separator: "-")
        guard parts.count == 2 || parts.count == 3 else { return nil }
        let number = parts.count == 3 ? Int(parts[2]) : 1
        guard let number else { return nil }
        return (parts[0] + "-" + parts[1], number)
    }

    /// 今開いた 1 本は必ず残す（端末の時計が戻ると、名前の上では古く見えるため）。
    private static func prune(directory: URL, keep: Int, current: String) {
        let fm = FileManager.default
        let names = (try? fm.contentsOfDirectory(atPath: directory.path)) ?? []
        let logs = names.filter { $0 != current }
            .compactMap { name in order(of: name).map { (name, $0) } }
            .sorted { $0.1 < $1.1 }
        for (name, _) in logs.dropLast(max(keep, 1) - 1) {
            try? fm.removeItem(at: directory.appendingPathComponent(name))
        }
    }
}
#endif
