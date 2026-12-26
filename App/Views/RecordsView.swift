import PaintCore
import SwiftUI

/// 「きろく」の画面。端末の中に残した回を、ランキング（面積の大きい順・上位 10）と
/// さいきん（新しい順）で切り替えて見せる。
struct RecordsView: View {
    enum Tab: Hashable { case ranking, recent }

    let history: PlayHistory
    let onClose: () -> Void
    @State private var tab: Tab

    init(history: PlayHistory, initialTab: Tab = .ranking, onClose: @escaping () -> Void) {
        self.history = history
        self.onClose = onClose
        _tab = State(initialValue: initialTab)
    }

    private static let dateFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ja_JP")
        f.dateFormat = "M/d HH:mm"
        return f
    }()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                Picker("ならび", selection: $tab) {
                    Text("ランキング").tag(Tab.ranking)
                    Text("さいきん").tag(Tab.recent)
                }
                .pickerStyle(.segmented)
                .padding()
                if history.records.isEmpty {
                    Spacer()
                    Text("まだ きろくが ありません")
                        .font(.title3.bold())
                    Text("あそぶと、ここに のこります")
                        .font(.body)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                    Spacer()
                } else {
                    List {
                        switch tab {
                        case .ranking:
                            ForEach(Array(history.ranking.enumerated()), id: \.offset) { i, r in
                                row(rank: i + 1, r)
                            }
                        case .recent:
                            ForEach(Array(history.recent.enumerated()), id: \.offset) { _, r in
                                row(rank: nil, r)
                            }
                        }
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("きろく")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("とじる", action: onClose)
                }
            }
        }
    }

    private func row(rank: Int?, _ r: PlayRecord) -> some View {
        HStack(spacing: 12) {
            if let rank {
                Text("\(rank)")
                    .font(.title3.bold())
                    .frame(width: 36)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(String(format: "%.2f m²", r.area))
                    .font(.title3.bold())
                Text(Tatami.text(squareMeters: r.area))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text(Self.dateFormat.string(from: r.date))
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .monospacedDigit()
        .padding(.vertical, 4)
    }
}
