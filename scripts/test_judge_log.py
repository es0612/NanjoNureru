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

    def test_new_columns_do_not_change_the_verdict(self):
        # 2026-12-13: leftMB・gfxMB の欄を足した。欄があってもなくても、合否は同じ。
        def with_columns(lines):
            return [f"{text} leftMB=1500 gfxMB=300" for text in lines]

        def pass_fail(results):
            return [v for v in verdicts(results) if v != "INFO"]

        cases = [
            ([line("scanning", 0, 470)] + lap(7.75, 1015), True),
            ([line("scanning", 0, 470)] + lap(0.2, 900), True),
            ([line("scanning", 0, 470)] + lap(5.3, 540), False),
            (lap(1.0, 600, fps=30), False),
            (lap(0.2, 1000) + lap(0.2, 1050) + lap(0.2, 1150), True),
            (lap(0.2, 1000) + lap(0.2, 1010) + lap(0.2, 1020), True),
            ([line("playing", 0.5, 600) for _ in range(10)], False),
        ]
        for lines, stationary in cases:
            old = pass_fail(judge(lines, stationary))
            new = pass_fail(judge(with_columns(lines), stationary))
            self.assertEqual(old, new)

    def test_old_log_has_no_info_line(self):
        results = judge([line("scanning", 0, 470)] + lap(5.3, 540), stationary=False)
        self.assertNotIn("INFO", verdicts(results))

    def test_new_columns_are_reported_as_info(self):
        lines = [f"{line('scanning', 0, 470)} leftMB=2000 gfxMB=100"]
        lines += [f"{text} leftMB=900 gfxMB=350" for text in lap(5.3, 540)]
        info = [text for v, text in judge(lines, stationary=False) if v == "INFO"]
        self.assertEqual(len(info), 1)
        self.assertIn("900MB", info[0])
        self.assertIn("350MB", info[0])

    def test_all_zero_columns_are_reported_as_not_measured(self):
        # Simulator では leftMB・gfxMB が 0 のまま出る（2026-12-13）。「残り 0MB」と読ませない。
        lines = [f"{text} leftMB=0 gfxMB=0" for text in lap(1.2, 42)]
        info = [text for v, text in judge(lines, stationary=False) if v == "INFO"]
        self.assertEqual(len(info), 1)
        self.assertIn("取れていない", info[0])
        self.assertNotIn("最小 0MB", info[0])

    def test_broken_new_column_does_not_crash(self):
        lines = [f"{text} leftMB=nan gfxMB=" for text in lap(5.3, 540)]
        self.assertNotIn("FAIL", verdicts(judge(lines, stationary=False)))

    def test_mixed_log_text_between_lines_is_ignored(self):
        # 端末の中のファイルには [RP] lap=1 done の行も入る
        lines = lap(0.2, 1000) + ["[RP] lap=1 done"] + lap(0.2, 1010)
        self.assertNotIn("FAIL", verdicts(judge(lines, stationary=True)))

    def test_empty_log_fails(self):
        self.assertEqual(verdicts(judge(["UNLOCKED", "Launched"], stationary=False)), ["FAIL"])


if __name__ == "__main__":
    unittest.main()
