#!/usr/bin/env python3
"""実機のログ（1 秒に 1 行の [RP]）を読み、設計 §7 の物差しで合否を出す。

数字を人が目で追うと見落とす（2026-12-06: 置きっぱなしで 1 周 7.75m² という、
ありえない面積を見逃した）。その場で機械に判定させる。

使い方:
  python3 scripts/judge_log.py build/device.log              # 手で遊んだ回
  python3 scripts/judge_log.py --stationary build/device.log # 置きっぱなしの自動連射（autoFire）
  python3 scripts/judge_log.py build/rp-logs/rp-….log        # 端末の中から取り出したログ（make device-pull）
終了コード: FAIL が 1 つでもあれば 1、なければ 0。

leftMB（残りメモリ）・gfxMB（画像系のメモリ）の欄は、あれば INFO として出す。合否には使わない
（線をまだ決めていない。2026-12-13）。
"""
import argparse
import re
import sys

MIN_AVG_FPS = 50  # §7 #4
MAX_LAP_MEMORY_GROWTH_MB = 100  # §7 #3
MAX_STATIONARY_AREA = 0.5  # 置きっぱなしでは同じ所にしか当たらない（約 10cm 四方＋しぶきの大きさ）

LINE = re.compile(r"\[RP\] fps=")


def parse(lines):
    rows = []
    for line in lines:
        if not LINE.search(line):
            continue
        fields = dict(re.findall(r"(\w+)=([^\s]+)", line[line.index("[RP]"):]))
        rows.append(fields)
    return rows


def numbers(rows, key):
    """欄の値を数として集める。欄が無い行、数でない値（nan・空）は飛ばす。"""
    values = []
    for r in rows:
        try:
            v = float(r[key])
        except (KeyError, ValueError):
            continue
        if v == v and v >= 0:
            values.append(v)
    return values


def laps(rows):
    """周ごとに、プレイ中の fps と、結果画面の最後の行（＝結果が出てからしばらく後）を返す。"""
    result, fps, last_finished = [], [], None
    for r in rows:
        phase = r.get("phase")
        if phase == "playing":
            if last_finished is not None:
                result.append((fps, last_finished))
                fps, last_finished = [], None
            fps.append(int(r["fps"]))
        elif phase == "finished":
            last_finished = r
        elif phase in ("scanning", "ready") and last_finished is not None:
            result.append((fps, last_finished))
            fps, last_finished = [], None
    if last_finished is not None:
        result.append((fps, last_finished))
    return result


def judge(lines, stationary):
    """(判定, 文) の並びを返す。判定は PASS / FAIL / WARN。"""
    out = []
    rows = parse(lines)
    if not rows:
        return [("FAIL", "[RP] の行がない（起動しなかった、またはログが取れていない）")]
    done = laps(rows)
    if not done:
        out.append(("FAIL", "1 周も結果画面まで行っていない（§7 #2）"))
    for n, (fps, end) in enumerate(done, 1):
        area = float(end["area"])
        mem = float(end["footMB"])
        if fps:
            avg = sum(fps) / len(fps)
            verdict = "PASS" if avg >= MIN_AVG_FPS else "FAIL"
            out.append((verdict, f"{n} 周目: 平均 {avg:.1f}fps・最低 {min(fps)}fps（§7 #4: 平均 {MIN_AVG_FPS} 以上）"))
        out.append(("PASS", f"{n} 周目: 結果まで行った。面積 {area:.2f}m²・メモリ {mem:.0f}MB"))
        if stationary:
            verdict = "PASS" if area <= MAX_STATIONARY_AREA else "FAIL"
            out.append((verdict, f"{n} 周目: 置きっぱなしの面積 {area:.2f}m²（{MAX_STATIONARY_AREA}m² 以下のはず。超えたら重なりを数えている）"))
    if len(done) >= 3:
        first = float(done[0][1]["footMB"])
        third = float(done[2][1]["footMB"])
        verdict = "PASS" if third <= first + MAX_LAP_MEMORY_GROWTH_MB else "FAIL"
        out.append((verdict, f"3 周目のメモリ {third:.0f}MB ≦ 1 周目 {first:.0f}MB ＋{MAX_LAP_MEMORY_GROWTH_MB}MB（§7 #3）"))
    left, gfx = numbers(rows, "leftMB"), numbers(rows, "gfxMB")
    if left or gfx:
        parts = []
        if left and max(left) > 0:
            parts.append(f"残りメモリの最小 {min(left):.0f}MB")
        if gfx and max(gfx) > 0:
            parts.append(f"画像系のメモリの最大 {max(gfx):.0f}MB")
        if parts:
            out.append(("INFO", "・".join(parts) + "（合否には使わない）"))
        else:
            out.append(("INFO", "残りメモリ・画像系のメモリの欄は 0 のままで、値が取れていない（Simulator では 0 になる）"))
    surfaces = numbers(rows, "surfaces")
    if surfaces:
        out.append(("INFO", f"登録した面の数の最大 {max(surfaces):.0f}（同じ所を撃ち続けて増えるなら、同じ所を別の面として数えている。合否には使わない）"))
    hits = [line for line in lines if "[RPH] " in line]
    if hits:
        estimated = sum(1 for line in hits if " est=1" in line)
        out.append(("INFO", f"着弾の記録 {len(hits)} 発（うち推定の平面 {estimated} 発。合否には使わない）"))
    if any("signal 9" in line for line in lines):
        out.append(("WARN", "signal 9 で終わった（メモリ不足の強制終了か、上にスワイプして閉じたか。iPhone のクラッシュ記録で確かめる）"))
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("log")
    parser.add_argument("--stationary", action="store_true", help="置きっぱなしの自動連射（autoFire）の回")
    args = parser.parse_args()
    with open(args.log, encoding="utf-8", errors="replace") as f:
        results = judge(f.read().splitlines(), args.stationary)
    for verdict, text in results:
        print(f"{verdict}  {text}")
    failed = any(v == "FAIL" for v, _ in results)
    print("RESULT: FAIL" if failed else "RESULT: PASS")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
