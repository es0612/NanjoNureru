#!/usr/bin/env python3
"""描き方の比べ（計測用のビルド、または起動の合図 drawProbe）の 2 周目を読み、メモリが戻らない描き方を探す。

使い方: python3 scripts/draw_probe.py [ログ]   （既定は build/device.log）

読み方の線（測る前に決めた。2026-12-27）:
- 段が替わってから 2 秒ぶんは読まない（切り替わりの途中のため）
- しぶきを出す段は、画面に 5 枚以上写っている秒だけを読む。読める秒が 2 秒未満の描き方があれば INCOMPLETE
- 今の描き方（play）と何も出さない（none）の差が 300MB 未満 → 再現していないので、判断しない
- 最後の play の差が、最初の play の差の半分未満か 2 倍超 → 途中で様子が変わったので、判断しない
- 各描き方の「none からの差」が、play の差の 25% 以下 → 候補。50% 以下 → 一部だけ効く。それ以外 → 変わらない
値はどれも真ん中の値（中央値）。候補が出ても、その描き方で 1 周遊んで増えないことを確かめるまでは「直った」と書かない。
"""
import re
import statistics
import sys

GAP_MB = 300
SKIP_ROWS = 2
MIN_ROWS = 2
MIN_SEEN = 5
CANDIDATE = 0.25
PARTIAL = 0.5
NAMES = {"cutout": "切り抜き", "merged": "まとめたメッシュ", "noHDR": "HDR を切る", "balls": "弾だけ"}


def read(lines):
    """[RP] の行を、段（同じ stage が続く間）ごとにまとめる。"""
    stages, last = [], None
    for raw in lines:
        if "[RP] fps=" not in raw:
            continue
        f = dict(re.findall(r"(\w+)=([^\s]+)", raw[raw.index("[RP] fps="):]))
        try:
            key = (int(f["lap"]), int(f["stage"]))
            row = {"gfx": float(f["gfxMB"]), "fps": int(f["fps"]), "seen": int(f["seen"])}
            kind, playing = f["draw"], f["phase"] == "playing"
        except (KeyError, ValueError):
            continue
        # 2 周目（lap=1）だけを読む。結果画面の秒は入れない。
        if key[0] != 1 or key[1] < 0 or not playing:
            last = None
            continue
        if key != last:
            stages.append({"kind": kind, "rows": []})
            last = key
        stages[-1]["rows"].append(row)
    for s in stages:
        s["rows"] = [r for r in s["rows"][SKIP_ROWS:] if s["kind"] in ("none", "balls") or r["seen"] >= MIN_SEEN]
    return stages


def level(rows):
    return statistics.median(r["gfx"] for r in rows)


def report(stages):
    if not stages:
        return ["RESULT: INCOMPLETE（2 周目の描き方の比べの行が無い。計測用のビルドで 2 周遊ぶ）"]
    rows = {}
    for s in stages:
        rows.setdefault(s["kind"], []).extend(s["rows"])
    short = [k for k in ("none", "play", *NAMES) if len(rows.get(k, [])) < MIN_ROWS]
    plays = [s["rows"] for s in stages if s["kind"] == "play"]
    if short or len(plays) < 2 or any(len(p) < MIN_ROWS for p in plays):
        return [f"RESULT: INCOMPLETE（読める秒が足りない: {'・'.join(short) or 'play の片方'}。塗った所を画面に入れて歩く）"]
    base = level(rows["none"])
    gap = level(rows["play"]) - base
    out = [f"何も出さない {base:.0f}MB・今の描き方 {base + gap:.0f}MB（差 {gap:+.0f}MB）"]
    if gap < GAP_MB:
        return out + [f"RESULT: 再現していない（差の線は {GAP_MB}MB）。判断しない"]
    first, last = level(plays[0]) - base, level(plays[-1]) - base
    if first <= 0 or not 0.5 <= last / first <= 2:
        return out + [f"RESULT: 判断しない（今の描き方の差が、最初 {first:+.0f}MB・最後 {last:+.0f}MB と変わった）"]
    found = []
    for kind, name in NAMES.items():
        diff = level(rows[kind]) - base
        share = diff / gap
        word = "候補" if share <= CANDIDATE else "一部だけ効く" if share <= PARTIAL else "変わらない"
        if word == "候補":
            found.append(name)
        out.append(f"{name}: {diff:+.0f}MB（今の {share:.0%}）・{statistics.mean(r['fps'] for r in rows[kind]):.0f}fps → {word}")
    return out + [f"RESULT: 候補 {'・'.join(found) if found else 'なし'}"]


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else "build/device.log"
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = report(read(f))
    print("\n".join(lines))
    sys.exit(1 if any("INCOMPLETE" in line for line in lines) else 0)
