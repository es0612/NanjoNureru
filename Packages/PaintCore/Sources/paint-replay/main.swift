import Foundation
import PaintCore
import simd

// 実機の着弾の記録（Debug のログの [RPH] の行）を、今の数え方で数え直す。
//
// 使い方: make replay-hits LOG=build/rp-logs/<ファイル>
// 数え方を変える前と後で同じログを流すと、同じ着弾で面積を比べられる。
// 揺れの大きさ（向き・奥行き・横の広がり）は、置きっぱなしの回で読む。歩いて塗った回では、照準の動きも入る。

func percentile(_ values: [Float], _ p: Float) -> Float {
    guard !values.isEmpty else { return 0 }
    let sorted = values.sorted()
    return sorted[min(sorted.count - 1, Int((Float(sorted.count - 1) * p).rounded()))]
}

guard CommandLine.arguments.count == 2,
      let text = try? String(contentsOfFile: CommandLine.arguments[1], encoding: .utf8)
else {
    print("使い方: paint-replay <ログのファイル>")
    exit(2)
}

var order: [Int] = []
var byLap: [Int: [HitRecord]] = [:]
var loggedAreas: [Float] = []
var lastPhase = ""
for line in text.split(whereSeparator: \.isNewline).map(String.init) {
    if let hit = HitRecord(logLine: line) {
        if byLap[hit.lap] == nil { order.append(hit.lap) }
        byLap[hit.lap, default: []].append(hit)
    } else if let start = line.range(of: "[RP] fps=") {
        // 実機が出した面積（周の終わりの値）。数え直しと合うかを見るために読む。
        var fields: [Substring: Substring] = [:]
        for part in line[start.lowerBound...].split(separator: " ") {
            let pair = part.split(separator: "=", maxSplits: 1)
            if pair.count == 2 { fields[pair[0]] = pair[1] }
        }
        let phase = String(fields["phase"] ?? "")
        if phase == "finished", lastPhase == "playing", let area = Float(fields["area"] ?? "") { loggedAreas.append(area) }
        if !phase.isEmpty { lastPhase = phase }
    }
}

guard !order.isEmpty else {
    print("REPLAY: [RPH] の行がありません（着弾の記録が入る前のビルドのログか、1 発も当たっていない）")
    exit(1)
}

for (index, lap) in order.enumerated() {
    let hits = byLap[lap] ?? []
    var area = PaintedArea()
    for hit in hits { area.paintDisc(center: hit.position, normal: hit.normal, radius: hit.countedRadius) }

    let mean = simd_normalize(hits.reduce(SIMD3<Float>(repeating: 0)) { $0 + $1.normal })
    let centroid = hits.reduce(SIMD3<Float>(repeating: 0)) { $0 + $1.position } / Float(hits.count)
    // ログの法線は小数 4 桁なので、長さを 1 に戻してから測る（acos は 0° の近くで誤差が大きい）。
    let angles = hits.map { hit -> Float in
        let n = simd_normalize(hit.normal)
        return atan2(simd_length(simd_cross(n, mean)), simd_dot(n, mean)) * 180 / .pi
    }
    let depths = hits.map { simd_dot($0.position - centroid, mean) }
    let sideways = hits.map { hit -> Float in
        let offset = hit.position - centroid
        return simd_length(offset - mean * simd_dot(offset, mean))
    }
    let distances = hits.map { simd_distance($0.camera, $0.position) }
    let estimated = hits.filter(\.estimated).count
    let placed = hits.filter(\.placed).count
    let logged = index < loggedAreas.count ? String(format: "%.2f", loggedAreas[index]) : "なし"

    print(String(format: "REPLAY %d 周目（lap=%d）: 着弾 %d 発（推定の平面 %d 発・見た目を置いた %d 枚）", index + 1, lap, hits.count, estimated, placed))
    print(String(format: "  数え直した面積 %.2f m²（実機が出した値 %@）・登録した面 %d", area.squareMeters, logged, area.surfaceCount))
    print(String(
        format: "  向きの揺れ: 中央 %.1f°・95%% %.1f°・最大 %.1f° ／ 奥行きの幅（5〜95%%）: %.1f cm ／ 横の広がり（95%%）: %.1f cm ／ 距離の中央 %.2f m",
        percentile(angles, 0.5), percentile(angles, 0.95), angles.max() ?? 0,
        (percentile(depths, 0.95) - percentile(depths, 0.05)) * 100, percentile(sideways, 0.95) * 100,
        percentile(distances, 0.5)
    ))
}
