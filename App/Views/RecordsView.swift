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
                HStack(spacing: 8) {
                    tabButton("ランキング", .ranking)
                    tabButton("さいきん", .recent)
                }
                .padding(16)
                if history.records.isEmpty {
                    empty
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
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
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                    // 2 つの並びは行の番号が同じなので、分けておかないと前の並びの行が残る。切り替えると上から見せる
                    .id(tab)
                }
            }
            .foregroundStyle(Color.ink)
            .frame(maxWidth: .infinity)
            .background(Color.page.ignoresSafeArea())
            .navigationTitle("きろく")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.page, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("とじる", action: onClose)
                }
            }
        }
        .tint(Color(hex: AppPalette.buttonShade))
    }

    private var empty: some View {
        VStack(spacing: 8) {
            Spacer()
            PaintedMats(fills: [0, 0, 0, 0])
                .frame(height: 120)
                .padding(.bottom, 16)
            Text("まだ きろくが ありません")
                .font(AppFont.black(20, relativeTo: .title3))
            Text("あそぶと、ここに のこります")
                .foregroundStyle(Color.inkSoft)
            Spacer()
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 32)
    }

    private func tabButton(_ title: String, _ value: Tab) -> some View {
        let isOn = tab == value
        return Button {
            tab = value
        } label: {
            Text(title)
                .font(AppFont.black(17, relativeTo: .headline))
                .foregroundStyle(isOn ? Color.page : Color.ink)
                .padding(.horizontal, 8)
                .frame(maxWidth: .infinity, minHeight: 48)
                .background(isOn ? Color.ink : Color(hex: AppPalette.card), in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    /// 1 位から 3 位は、順位をペンキのしぶきにのせる。
    private func row(rank: Int?, _ r: PlayRecord) -> some View {
        HStack(spacing: 12) {
            if let rank {
                Text("\(rank)")
                    .font(AppFont.fixed(rank < 10 ? 22 : 19))
                    .frame(width: 48, height: 48)
                    .background {
                        if rank <= 3 {
                            SplatShape(seed: rank * 5 + 6, bodyRatio: 0.44)
                                .fill(Color(hex: [AppPalette.orange, AppPalette.cyan, AppPalette.lime][rank - 1]))
                        }
                    }
            }
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(Tatami.number(squareMeters: r.area)).font(AppFont.black(26, relativeTo: .title2))
                    Text("畳").font(AppFont.black(16, relativeTo: .headline))
                }
                Text(String(format: "%.2f m²", r.area))
                    .font(.subheadline)
                    .foregroundStyle(Color.inkSoft)
            }
            Spacer(minLength: 8)
            Text(Self.dateFormat.string(from: r.date))
                .font(.subheadline)
                .foregroundStyle(Color.inkSoft)
        }
        .monospacedDigit()
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 72)
        .background(Color(hex: AppPalette.card), in: RoundedRectangle(cornerRadius: 20))
    }
}
