#if DEBUG
import Foundation
import Testing
@testable import RoomPaint

struct MetricsLogTests {
    /// テストごとに別の空のフォルダを使う。
    private func tempDirectory() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("rp-logs-test-\(UUID().uuidString)")
    }

    private func logNames(in directory: URL) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: directory.path)) ?? []).sorted()
    }

    private let start = Date(timeIntervalSince1970: 1_797_000_000)

    @Test func firstLaunchCreatesOneFile() {
        let dir = tempDirectory()
        let log = MetricsLog(directory: dir, now: start)
        #expect(logNames(in: dir) == [MetricsLog.fileName(for: start, suffix: 1)])
        #expect(log.fileURL != nil)
    }

    @Test func writeAppendsLines() throws {
        let dir = tempDirectory()
        let log = MetricsLog(directory: dir, now: start)
        log.write("[RP] fps=60 splats=0")
        log.write("[RP] fps=59 splats=1")
        let text = try String(contentsOf: #require(log.fileURL), encoding: .utf8)
        #expect(text == "[RP] fps=60 splats=0\n[RP] fps=59 splats=1\n")
    }

    /// 11 回目・12 回目の起動まで時計を進めて、残るのがいつも新しい 10 本であることを確かめる。
    @Test func keepsOnlyNewestTenAcrossManyLaunches() {
        let dir = tempDirectory()
        var names: [String] = []
        for launch in 0 ..< 12 {
            let now = start.addingTimeInterval(Double(launch) * 3600)
            _ = MetricsLog(directory: dir, now: now)
            names.append(MetricsLog.fileName(for: now, suffix: 1))
            let expected = Array(names.suffix(10)).sorted()
            #expect(logNames(in: dir) == expected, "起動 \(launch + 1) 回目")
        }
        #expect(!logNames(in: dir).contains(names[0]))
        #expect(!logNames(in: dir).contains(names[1]))
    }

    /// 同じ秒に 2 回・3 回起動しても、前のファイルを上書きしない。
    @Test func sameSecondGetsAnotherName() throws {
        let dir = tempDirectory()
        let first = MetricsLog(directory: dir, now: start)
        first.write("first")
        let second = MetricsLog(directory: dir, now: start)
        second.write("second")
        _ = MetricsLog(directory: dir, now: start)
        #expect(logNames(in: dir).count == 3)
        #expect(first.fileURL != second.fileURL)
        #expect(try String(contentsOf: #require(first.fileURL), encoding: .utf8) == "first\n")
        #expect(try String(contentsOf: #require(second.fileURL), encoding: .utf8) == "second\n")
    }

    /// 同じ秒の 2 本目（-2）は 1 本目より新しいとして数える: 残す数を 1 にすると、最後に開いた 1 本だけが残る。
    @Test func sameSecondFilesAreOrderedBySuffix() {
        let dir = tempDirectory()
        _ = MetricsLog(directory: dir, now: start, keep: 1)
        _ = MetricsLog(directory: dir, now: start, keep: 1)
        #expect(logNames(in: dir) == [MetricsLog.fileName(for: start, suffix: 2)])
    }

    /// 端末の時計が戻っても、今開いた 1 本は消さず、書き込める。その後の起動でも同じ。
    @Test func clockMovedBackKeepsTheCurrentFile() throws {
        let dir = tempDirectory()
        for launch in 0 ..< 10 {
            _ = MetricsLog(directory: dir, now: start.addingTimeInterval(Double(launch) * 3600))
        }
        for launch in 0 ..< 3 {
            let past = start.addingTimeInterval(-86400 + Double(launch) * 3600)
            let log = MetricsLog(directory: dir, now: past)
            log.write("after clock change \(launch)")
            let url = try #require(log.fileURL)
            #expect(FileManager.default.fileExists(atPath: url.path), "時計を戻した後の起動 \(launch + 1) 回目")
            #expect(try String(contentsOf: url, encoding: .utf8) == "after clock change \(launch)\n")
            #expect(logNames(in: dir).count == 10)
        }
    }

    /// ログ以外のファイルは消さない。
    @Test func leavesOtherFilesAlone() throws {
        let dir = tempDirectory()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let other = dir.appendingPathComponent("memo.txt")
        try Data("keep".utf8).write(to: other)
        for launch in 0 ..< 12 {
            _ = MetricsLog(directory: dir, now: start.addingTimeInterval(Double(launch)))
        }
        #expect(FileManager.default.fileExists(atPath: other.path))
        #expect(logNames(in: dir).count == 11)
    }

    /// 書けない場所を渡しても落ちず、書き込みは何もしない。
    @Test func unwritableDirectoryDoesNotCrash() {
        let log = MetricsLog(directory: URL(fileURLWithPath: "/dev/null/rp-logs"), now: start)
        log.write("[RP] fps=60")
        #expect(log.fileURL == nil)
    }
}
#endif
