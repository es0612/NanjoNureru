#!/usr/bin/env python3
"""fx_compare.py のテスト。使い方: python3 scripts/test_fx_compare.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from fx_compare import read, report  # noqa: E402
from judge_log import judge  # noqa: E402


def lap(n, top, seconds=60, placed=200, fx=None, phase="playing"):
    fx = (255 if n == 0 else 16) if fx is None else fx
    return [
        f"[RP] fps=60 splats=9 phase={phase} remaining=30.0 area=0.90 footMB=900 shots=9 misses=0 firing=1 "
        f"placed={placed} leftMB=2000 gfxMB={110 if i == 0 else top} surfaces=1 lap={n} fx={fx} fxBase=0"
        for i in range(seconds)
    ]


def result(lines):
    return [line for line in report(read(lines)) if line.startswith("RESULT")]


class FxCompareTests(unittest.TestCase):
    def test_effective(self):
        self.assertIn("効いた（+1090MB → +90MB）", result(lap(0, 200) + lap(1, 1200))[0])

    def test_partly_effective(self):
        self.assertIn("一部だけ効いた", result(lap(0, 600) + lap(1, 1200))[0])

    def test_not_effective(self):
        self.assertIn("効いていない", result(lap(0, 1100) + lap(1, 1200))[0])

    def test_no_growth_in_old_settings_is_not_a_success(self):
        self.assertIn("再現していない", result(lap(0, 120) + lap(1, 300))[0])

    def test_growth_on_the_result_screen_counts(self):
        lines = lap(0, 200) + lap(0, 900, seconds=5, phase="finished") + lap(1, 1000)
        self.assertIn("効いていない", result(lines)[0])

    def test_short_or_empty_laps_are_incomplete(self):
        for lines in (lap(0, 200), lap(0, 200) + lap(1, 1200, seconds=10), lap(0, 200, placed=5) + lap(1, 1200), []):
            self.assertIn("INCOMPLETE", result(lines)[0])

    def test_same_settings_in_both_laps_is_incomplete(self):
        self.assertIn("INCOMPLETE", result(lap(0, 200, fx=16) + lap(1, 1200, fx=16))[0])

    def test_old_and_broken_lines_are_skipped(self):
        old = "[RP] fps=60 phase=playing gfxMB=1 placed=1"
        self.assertEqual(read([old, "[RP] fps=x lap=1"]), [])

    def test_new_columns_do_not_break_judge_log(self):
        lines = lap(0, 200) + lap(0, 200, seconds=3, phase="finished")
        self.assertNotIn("FAIL", [v for v, _ in judge(lines, stationary=False)])


if __name__ == "__main__":
    unittest.main()
