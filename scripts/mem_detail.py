#!/usr/bin/env python3
"""メモリの内訳つきのログ（起動の合図 memDetail）を読み、増えた分が何のメモリかを出す。

使い方: python3 scripts/mem_detail.py [ログ]   （既定は build/device.log）

読み方の線（測る前に決めた。2026-12-14）:
- 画像系のメモリ（gfxMB）の最大と最小の差が 300MB 未満 → 増えなかった（その回では再現していない）
- 差の半分以上を、Metal の確保（mtlMB）か、メモリの種類（tags）のどれかが一緒に動いた → それが中身
- どれも動いていない → このプロセスから見える所には無い（別の調べ方が要る）
"""
import re
import statistics
import sys

GROWTH_MB = 300


def fields(text):
    return dict(re.findall(r"(\w+)=([^\s]+)", text))


def read(lines):
    """計測の行 [RP] に、すぐ後ろの内訳の行 [RPM] を付ける。壊れた行は捨てる。"""
    rows = []
    for raw in lines:
        if "[RP] fps=" in raw:
            f = fields(raw[raw.index("[RP] fps="):])
            try:
                rows.append({"gfx": float(f["gfxMB"]), "foot": float(f["footMB"]), "fps": int(f["fps"]),
                             "phase": f.get("phase", "?")})
            except (KeyError, ValueError):
                continue
        elif "[RPM] " in raw and rows and "mtl" not in rows[-1]:
            f = fields(raw[raw.index("[RPM]"):])
            try:
                tags = {}
                for part in f.get("tags", "").split(","):
                    if ":" in part:
                        name, mb = part.split(":", 1)
                        tags[name] = float(mb)
                rows[-1].update({"mtl": float(f["mtlMB"]), "tags": tags, "track": f.get("track", "?"),
                                 "coach": f.get("coach") == "1", "thermal": f.get("thermal", "?"),
                                 "planes": f.get("planes", "?")})
            except (KeyError, ValueError):
                continue
    return rows


def report(rows):
    detailed = [r for r in rows if "mtl" in r]
    if not detailed:
        return ["RESULT: INCOMPLETE（メモリの内訳の行 [RPM] が無い。起動の合図 memDetail を付けて取り直す）"]
    low = min(detailed, key=lambda r: r["gfx"])
    high = max(detailed, key=lambda r: r["gfx"])
    growth = high["gfx"] - low["gfx"]
    out = [f"内訳つきの記録 {len(detailed)} 秒。画像系のメモリ: 最小 {low['gfx']:.0f}MB → 最大 {high['gfx']:.0f}MB"
           f"（全体は {low['foot']:.0f} → {high['foot']:.0f}MB）"]

    moves = [("Metal の確保", high["mtl"] - low["mtl"], low["mtl"], high["mtl"])]
    for name in sorted(set(low["tags"]) | set(high["tags"])):
        before, after = low["tags"].get(name, 0.0), high["tags"].get(name, 0.0)
        moves.append((name, after - before, before, after))
    moves.sort(key=lambda m: -abs(m[1]))
    for name, diff, before, after in moves:
        if abs(diff) >= 20:
            out.append(f"  {name}: {before:.0f} → {after:.0f}MB（{diff:+.0f}）")

    out.append(f"最大のとき: 追跡 {high['track']}・案内の重ね表示 {'出ている' if high['coach'] else '出ていない'}"
               f"・熱の状態 {high['thermal']}・{high['fps']}fps・平面 {high['planes']}")
    lost = [r for r in detailed if r["track"] != "normal"]
    if lost:
        normal = [r["gfx"] for r in detailed if r["track"] == "normal"]
        out.append(f"追跡が normal でなかった {len(lost)} 秒（そのときの画像系の中央 {statistics.median(r['gfx'] for r in lost):.0f}MB"
                   + (f"／normal の秒の中央 {statistics.median(normal):.0f}MB）" if normal else "）"))

    if growth < GROWTH_MB:
        out.append(f"RESULT: 画像系のメモリは増えなかった（差 {growth:.0f}MB。線は {GROWTH_MB}MB）")
        return out
    named = [f"{name}（{diff:+.0f}MB）" for name, diff, _, _ in moves if diff >= growth / 2]
    if named:
        out.append(f"RESULT: 増えた分（{growth:+.0f}MB）は、{'・'.join(named)}と一緒に動いた")
    else:
        out.append(f"RESULT: 増えた分（{growth:+.0f}MB）は、Metal の確保にも、どの種類のメモリにも出ていない"
                   "（このプロセスから見える所には無い）")
    return out


if __name__ == "__main__":
    path = sys.argv[1] if len(sys.argv) > 1 else "build/device.log"
    with open(path, encoding="utf-8", errors="replace") as f:
        lines = report(read(f))
    print("\n".join(lines))
    sys.exit(1 if any("INCOMPLETE" in line for line in lines) else 0)
