#!/usr/bin/env python3
"""mem_detail.py のテスト。使い方: python3 scripts/test_mem_detail.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mem_detail import read, report  # noqa: E402


def second(gfx, mtl=100, tags="malloc:60,iosurface:30", track="normal", coach=0, thermal=0, fps=60, prefix=""):
    """1 秒ぶんの 2 行（計測の行と、メモリの内訳の行）を作る。"""
    return [
        f"{prefix}[RP] fps={fps} splats=10 phase=playing remaining=30.0 area=0.50 footMB={gfx + 360} shots=10 "
        f"misses=0 firing=1 placed=100 leftMB=3000 gfxMB={gfx} surfaces=1",
        f"{prefix}[RPM] mtlMB={mtl} track={track} planes=3 anchors=4 feat=500 coach={coach} thermal={thermal} "
        f"walkMs=2.5 tags={tags}",
    ]


def text(lines):
    return "\n".join(report(read(lines)))


def results(out):
    return "\n".join(line for line in out.splitlines() if line.startswith("RESULT"))


class MemDetailTests(unittest.TestCase):
    def test_flat_run_says_memory_did_not_grow(self):
        out = text(second(110) * 30)
        self.assertIn("RESULT: 画像系のメモリは増えなかった", results(out))

    def test_growth_that_moves_with_metal_is_named(self):
        lines = second(110, mtl=100) * 10 + second(1600, mtl=1580) * 10
        out = text(lines)
        self.assertIn("RESULT: 増えた分（+1490MB）は、Metal の確保（+1480MB）と一緒に動いた", results(out))

    def test_growth_that_moves_with_a_tag_is_named(self):
        lines = second(110, tags="malloc:60,iosurface:30") * 10 + second(900, tags="iosurface:800,malloc:62") * 10
        out = text(lines)
        self.assertIn("RESULT: 増えた分（+790MB）は、iosurface（+770MB）と一緒に動いた", results(out))

    def test_growth_seen_nowhere_is_said_plainly(self):
        lines = second(110) * 10 + second(1600) * 10
        out = text(lines)
        self.assertIn("RESULT: 増えた分（+1490MB）は、Metal の確保にも、どの種類のメモリにも出ていない", results(out))

    def test_a_tag_that_only_appears_at_the_peak_counts_from_zero(self):
        lines = second(110, tags="malloc:60") * 10 + second(900, tags="ioaccel:780,malloc:60") * 10
        self.assertIn("ioaccel（+780MB）と一緒に動いた", results(text(lines)))

    def test_states_at_the_peak_are_shown(self):
        lines = second(110) * 10 + second(1600, track="limited-features", coach=1, thermal=2, fps=17) * 5
        out = text(lines)
        self.assertIn("最大のとき: 追跡 limited-features・案内の重ね表示 出ている・熱の状態 2・17fps", out)
        self.assertIn("追跡が normal でなかった 5 秒", out)

    def test_console_prefix_and_broken_rows_are_tolerated(self):
        lines = second(110, prefix="2026-12-15 06:00:00 RoomPaint[1:2] ") * 10 + ["[RPM] mtlMB=x tags=", "[RP] fps=abc"]
        lines += second(1600, mtl=1580, prefix="2026-12-15 06:00:10 RoomPaint[1:2] ") * 10
        self.assertIn("Metal の確保（+1480MB）", results(text(lines)))

    def test_log_without_detail_rows_says_so(self):
        lines = [line for line in second(110) * 10 if "[RPM]" not in line]
        self.assertIn("RESULT: INCOMPLETE（メモリの内訳の行 [RPM] が無い", results(text(lines)))


if __name__ == "__main__":
    unittest.main()
