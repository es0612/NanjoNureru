#!/usr/bin/env python3
"""画面の効果を切った 1 周目と、前の設定の 2 周目を比べる（計測用のビルド、または起動の合図 fxCompare）。

使い方: python3 scripts/fx_compare.py [ログ]   （既定は build/device.log）

読み方の線（測る前に決めた。2026-12-22）:
- どちらかの周が 40 秒未満、または置いたしぶきが 100 枚未満 → INCOMPLETE（比べられない）
- 2 周目（前の設定）の画像系のメモリの増えが 300MB 未満 → 再現していないので、判断しない
- 2 周目は 300MB 以上増え、1 周目は 300MB 未満 → 効いた
- どちらも 300MB 以上で、1 周目の増えが 2 周目の半分以下 → 一部だけ効いた
- それ以外 → 効いていない（make mem-log で、何のメモリかを見る）
増えは、その起動の最小の値から数える。結果画面で眺めている間も増えたことがあるので、結果画面の秒も入れる。
周の順番の影響（後の周ほど温まっている）は、この 1 回では分けられない。
"""
import re
import statistics
import sys

GROWTH_MB = 300
MIN_SECONDS = 40
MIN_PLACED = 100


def read(lines):
    rows = []
    for raw in lines:
        if "[RP] fps=" not in raw:
            continue
        f = dict(re.findall(r"(\w+)=([^\s]+)", raw[raw.index("[RP] fps="):]))
        try:
            rows.append({"lap": int(f["lap"]), "fx": int(f["fx"]), "base": int(f["fxBase"]), "gfx": float(f["gfxMB"]),
                         "fps": int(f["fps"]), "placed": int(f["placed"]), "phase": f["phase"]})
        except (KeyError, ValueError):
            continue
    return rows


def report(rows):
    if not rows:
        return ["RESULT: INCOMPLETE（周と画面の効果の欄〔lap・fx〕がある行が無い。新しいビルドで取り直す）"]
    low = min(r["gfx"] for r in rows)
    out = [f"OS が最初に入れた設定 fxBase={rows[0]['base']}・画像系のメモリの最小 {low:.0f}MB"]
    growth, problems, fx = [], [], []
    for lap in (0, 1):
        mine = [r for r in rows if r["lap"] == lap]
        played = [r for r in mine if r["phase"] == "playing"]
        placed = max((r["placed"] for r in mine), default=0)
        if len(played) < MIN_SECONDS or placed < MIN_PLACED:
            problems.append(f"{lap + 1} 周目が足りない: {len(played)} 秒・{placed} 枚（{MIN_SECONDS} 秒・{MIN_PLACED} 枚以上が要る）")
            continue
        top = max(r["gfx"] for r in mine)
        growth.append(top - low)
        fx.append(played[-1]["fx"])
        fps = [r["fps"] for r in played]
        out.append(f"{lap + 1} 周目（{'効果を切った' if lap == 0 else '前の設定'}・fx={fx[-1]}）: 最大 {top:.0f}MB（{top - low:+.0f}）"
                   f"・平均 {statistics.mean(fps):.1f}fps・最低 {min(fps)}fps・{placed} 枚")
    if problems:
        return out + [f"RESULT: INCOMPLETE（{p}）" for p in problems]
    if fx[0] == fx[1]:
        return out + ["RESULT: INCOMPLETE（2 つの周の設定が同じ。比べる起動になっていない）"]
    light, old = growth
    if old < GROWTH_MB:
        out.append(f"RESULT: 再現していない（前の設定でも {old:+.0f}MB。線は {GROWTH_MB}MB）。効いたかは判断しない")
    elif light < GROWTH_MB:
        out.append(f"RESULT: 効いた（{old:+.0f}MB → {light:+.0f}MB）")
    elif light <= old / 2:
        out.append(f"RESULT: 一部だけ効いた（{old:+.0f}MB → {light:+.0f}MB）")
    else:
        out.append(f"RESULT: 効いていない（{old:+.0f}MB → {light:+.0f}MB）")
    return out


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else "build/device.log"
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = report(read(f))
    print("\n".join(lines))
    sys.exit(1 if any("INCOMPLETE" in line for line in lines) else 0)
