#!/usr/bin/env python3
"""draw_probe.py のテスト。使い方: python3 scripts/test_draw_probe.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from draw_probe import read, report  # noqa: E402

ORDER = ["none", "play", "none", "cutout", "none", "merged", "none", "noHDR", "none", "balls", "none", "play"]
HIGH = {"none": 390, "play": 1320, "cutout": 1320, "merged": 1320, "noHDR": 1320, "balls": 1320}


def row(stage, kind, gfx, seen=40, lap=1, phase="playing"):
    return (f"[RP] fps=60 splats=0 phase={phase} remaining=30.0 gfxMB={gfx} lap={lap} fx=1437 fxBase=16 "
            f"stage={stage} draw={kind} seen={seen}")


def run(seen=40, last_play=None, **levels):
    gfx = {**HIGH, **levels}
    lines = [row(-1, "play", 1300, lap=0)] * 60
    for i, kind in enumerate(ORDER):
        value = last_play if last_play and i == len(ORDER) - 1 else gfx[kind]
        # 頭の 2 秒は、前の段の値が残っている形にする
        lines += [row(i, kind, 5000, seen)] * 2 + [row(i, kind, value, seen)] * 3
    return lines + [row(11, "play", 9000, phase="finished")] * 3


def text(lines):
    return "\n".join(report(read(lines)))


class DrawProbeTest(unittest.TestCase):
    def test_candidate_is_named_and_others_are_not(self):
        out = text(run(cutout=400))
        self.assertIn("RESULT: 候補 切り抜き", out)
        self.assertNotIn("候補 切り抜き・", out)
        self.assertIn("まとめたメッシュ: +930MB（今の 100%）", out)

    def test_no_candidate(self):
        self.assertIn("RESULT: 候補 なし", text(run()))

    def test_partial_is_not_a_candidate(self):
        out = text(run(merged=390 + 400))
        self.assertIn("一部だけ効く", out)
        self.assertIn("候補 なし", out)

    def test_not_reproduced(self):
        self.assertIn("再現していない", text(run(play=600)))

    def test_changed_control_is_not_judged(self):
        self.assertIn("判断しない", text(run(last_play=500, cutout=400)))

    def test_looking_away_is_incomplete(self):
        self.assertIn("INCOMPLETE", text(run(seen=2)))

    def test_one_lap_or_old_log_is_incomplete(self):
        self.assertIn("INCOMPLETE", text([row(-1, "play", 1300, lap=0)] * 60))
        self.assertIn("INCOMPLETE", text(["[RP] fps=60 phase=playing gfxMB=100 lap=1 fx=24 fxBase=16"]))


if __name__ == "__main__":
    unittest.main()
