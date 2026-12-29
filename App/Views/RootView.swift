import AVFoundation
import PaintCore
import SwiftUI

/// タイトルとゲームの切り替え。「あそぶ」のたびに新しいゲーム（AR）を作る。
struct RootView: View {
    @State private var store: BestScoreStore
    @State private var playing: Bool
    @State private var session = 0
    @State private var showingRecords: Bool
    private var initialRecordsTab: RecordsView.Tab = .ranking

    init(startInGame: Bool = false) {
        let store = BestScoreStore()
        var openRecords = false
        #if DEBUG
        openRecords = Self.applyDebugRecordArguments(to: store)
        #endif
        _store = State(initialValue: store)
        _playing = State(initialValue: startInGame)
        _showingRecords = State(initialValue: openRecords)
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("debugRecordsRecent") { initialRecordsTab = .recent }
        #endif
    }

    var body: some View {
        Group {
            if playing {
                GameView(store: store) { playing = false }
                    .id(session)
            } else {
                TitleView(best: store.best, onPlay: {
                    session += 1
                    playing = true
                }, onRecords: { showingRecords = true })
            }
        }
        .sheet(isPresented: $showingRecords) {
            RecordsView(history: store.history, initialTab: initialRecordsTab) { showingRecords = false }
        }
        // 畳の明るい地に濃い文字の画面だけなので、端末が暗い表示でも明るいまま出す
        .preferredColorScheme(.light)
    }
}

#if DEBUG
extension RootView {
    /// 画面の確認用（Debug のビルドだけ）: 記録を 0 件・1 件・50 件に置き換える（debugRecords0／1／Full）。
    /// debugOpenRecords で、起動してすぐ「きろく」を開く（simctl では押せないため）。debugRecordsRecent で「さいきん」から開く。
    /// 置き換えは、ゲーム画面が結果まで進む（debugResult）より前に済ませたいので、init で行う。
    /// 戻り値は「きろく」を開いて始めるか。
    private static var debugRecordsApplied = false

    private static func applyDebugRecordArguments(to store: BestScoreStore) -> Bool {
        // RootView が作り直されても、置き換えは起動して 1 回だけ（遊んだ回を消さないため）。
        guard !debugRecordsApplied else { return false }
        debugRecordsApplied = true
        let args = ProcessInfo.processInfo.arguments
        let now = Date()
        if args.contains("debugRecords0") {
            store.replaceHistory(PlayHistory())
        } else if args.contains("debugRecords1") {
            store.replaceHistory(PlayHistory(records: [PlayRecord(date: now.addingTimeInterval(-3600), area: 2.37)]))
        } else if args.contains("debugRecordsFull") {
            let records = (0 ..< PlayHistory.capacity).map { i in
                PlayRecord(date: now.addingTimeInterval(Double(i - PlayHistory.capacity) * 5400),
                           area: Float((i * 37) % 23) * 0.31 + 0.12)
            }
            store.replaceHistory(PlayHistory(records: records))
        }
        return args.contains("debugOpenRecords")
    }
}
#endif
