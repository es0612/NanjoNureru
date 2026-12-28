#!/usr/bin/env python3
"""作りものの壁の計測（起動の合図 wallProbe）のログを読み、どの段で重くなったかを出す。

使い方: python3 scripts/wall_probe.py [ログ]   （既定は build/device.log）

読み方の線（測る前に決めた。2026-12-14）:
- それまでの段の最大より、画像系のメモリが 300MB 以上増えた段 → その段で変えたものが効いている
- fps の平均が 50 を下回り始めた段 → その段で変えたものが効いている
- どの段にも当たらない → 作りものの壁では再現しなかった（原因は、当たり判定・歩くこと・本物の着弾の側）
- 置いた枚数（placed）が段取りと違う段がある → 計測がうまく走っていない。数字を読まない
"""
import re
import statistics
import sys

JUMP_MB = 300
FPS_LINE = 50


def fields(text):
    return dict(re.findall(r"(\w+)=([^\s]+)", text))


def read(lines):
    """ログの行を、段ごとにまとめる。壊れた行は捨てる。"""
    stages, done = [], False
    for raw in lines:
        if "[RPW] done" in raw:
            done = True
        elif "[RPW] stage=" in raw:
            f = fields(raw[raw.index("[RPW]"):])
            try:
                stages.append({"index": int(f["stage"]), "count": int(f["count"]), "dist": float(f["dist"]),
                               "scale": float(f["scale"]), "shot": f["shot"] == "1",
                               "sway": f.get("sway") == "1", "rows": []})
            except (KeyError, ValueError):
                continue
        elif "[RP] fps=" in raw and stages:
            f = fields(raw[raw.index("[RP] fps="):])
            try:
                stages[-1]["rows"].append({"fps": int(f["fps"]), "foot": float(f["footMB"]), "gfx": float(f["gfxMB"]),
                                           "placed": int(f["placed"])})
            except (KeyError, ValueError):
                continue
    return {"stages": stages, "done": done}


def changed(before, after):
    """前の段から変えたものを、言葉にする。"""
    if after["shot"]:
        return "撮影を 1 回"
    if after["sway"]:
        return "壁を左右に揺らす"
    if before["count"] != after["count"]:
        return f"枚数を {before['count']} → {after['count']} 枚"
    if before["dist"] != after["dist"]:
        return f"距離を {before['dist']:.2f} → {after['dist']:.2f}m"
    if before["scale"] != after["scale"]:
        return f"倍率を {before['scale']:.2f} → {after['scale']:.2f} 倍"
    return "変更なし"


def report(data):
    out, results = [], []
    ceiling, before, fps_before = None, None, None
    for s in data["stages"]:
        if not s["rows"]:
            out.append(f"{s['index']} 段目: 計測の行が無い")
            continue
        gfx = [r["gfx"] for r in s["rows"]]
        # 段が替わった 1 秒は、板を置く処理が入るので fps から外す。
        fps = [r["fps"] for r in s["rows"][1:]] or [r["fps"] for r in s["rows"]]
        top, mean = max(gfx), statistics.mean(fps)
        out.append(
            f"{s['index']} 段目: {s['count']} 枚・{s['dist']:.2f}m・{s['scale']:.2f} 倍{'・撮影' if s['shot'] else ''}"
            f"{'・揺らす' if s['sway'] else ''}"
            f" → 画像系 最大 {top:.0f}MB（中央 {statistics.median(gfx):.0f}）・全体 最大 {max(r['foot'] for r in s['rows']):.0f}MB"
            f"・fps 平均 {mean:.1f}・最低 {min(fps)}")
        if before is not None:
            what = changed(before, s)
            if top - ceiling >= JUMP_MB:
                results.append(f"RESULT: {s['index']} 段目（{what}）で画像系のメモリが増えた（{ceiling:.0f} → {top:.0f}MB）")
            if mean < FPS_LINE <= fps_before:
                results.append(f"RESULT: {s['index']} 段目（{what}）で fps が {FPS_LINE} を下回った（平均 {mean:.1f}）")
        placed = s["rows"][-1]["placed"]
        if placed != s["count"]:
            results.append(f"RESULT: INCOMPLETE（{s['index']} 段目の置いた枚数が段取りと違う: {s['count']} 枚のはずが {placed} 枚）")
        ceiling = top if ceiling is None else max(ceiling, top)
        before, fps_before = s, mean
    if not data["done"]:
        results.append("RESULT: INCOMPLETE（最後まで走っていない。[RPW] done の行が無い。上の数字は途中まで）")
    elif not results:
        results.append(f"RESULT: 再現しなかった（どの段でも、画像系のメモリは +{JUMP_MB}MB 未満・fps は平均 {FPS_LINE} 以上）")
    return out + results


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else "build/device.log"
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = report(read(f))
    print("\n".join(lines))
    sys.exit(1 if any("INCOMPLETE" in line for line in lines) else 0)
