#!/usr/bin/env python3
"""judge_log.py のテスト。使い方: python3 scripts/test_judge_log.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from judge_log import judge  # noqa: E402


def line(phase, area, mem, fps=60, remaining=30.0):
    return (f"[RP] fps={fps} splats=10 phase={phase} remaining={remaining} "
            f"area={area} footMB={mem} shots=10 misses=0 firing=1 placed=10")


def lap(area, mem, fps=60):
    return [line("playing", area, mem, fps) for _ in range(3)] + [line("finished", area, mem, 60, 0.0) for _ in range(5)]


def verdicts(results):
    return [v for v, _ in results]


class JudgeLogTests(unittest.TestCase):
    def test_stationary_lap_with_room_sized_area_fails(self):
        # 2026-12-06 の実機: 置きっぱなしで 1 周 7.75m²（重なりを数えていた）
        results = judge([line("scanning", 0, 470)] + lap(7.75, 1015), stationary=True)
        self.assertIn("FAIL", verdicts(results))

    def test_stationary_lap_with_small_area_passes(self):
        results = judge([line("scanning", 0, 470)] + lap(0.2, 900), stationary=True)
        self.assertNotIn("FAIL", verdicts(results))

    def test_hand_play_with_large_area_passes(self):
        results = judge([line("scanning", 0, 470)] + lap(5.3, 540), stationary=False)
        self.assertNotIn("FAIL", verdicts(results))

    def test_low_fps_fails(self):
        results = judge(lap(1.0, 600, fps=30), stationary=False)
        self.assertIn("FAIL", verdicts(results))

    def test_memory_growing_over_three_laps_fails(self):
        results = judge(lap(0.2, 1000) + lap(0.2, 1050) + lap(0.2, 1150), stationary=True)
        self.assertIn("FAIL", verdicts(results))

    def test_three_laps_with_flat_memory_pass(self):
        results = judge(lap(0.2, 1000) + lap(0.2, 1010) + lap(0.2, 1020), stationary=True)
        self.assertNotIn("FAIL", verdicts(results))

    def test_never_finishing_fails(self):
        results = judge([line("playing", 0.5, 600) for _ in range(10)], stationary=False)
        self.assertIn("FAIL", verdicts(results))

    def test_empty_log_fails(self):
        self.assertEqual(verdicts(judge(["UNLOCKED", "Launched"], stationary=False)), ["FAIL"])


if __name__ == "__main__":
    unittest.main()
