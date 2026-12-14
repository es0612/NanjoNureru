#!/usr/bin/env python3
"""wall_probe.py のテスト。使い方: python3 scripts/test_wall_probe.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from wall_probe import read, report  # noqa: E402

# 段取りは Packages/PaintCore/Sources/PaintCore/WallProbe.swift と同じ形（枚数・距離・倍率・撮影）。
STAGES = [(0, 1.2, 1.0, 0, 0), (100, 1.2, 1.0, 0, 0), (285, 1.2, 1.0, 0, 0), (285, 1.2, 1.0, 1, 0),
          (285, 0.6, 1.0, 0, 0), (285, 0.6, 1.15, 0, 0), (285, 0.6, 1.3, 0, 0), (400, 0.6, 1.3, 0, 0),
          (400, 0.6, 1.3, 0, 1)]


def run(gfx=None, fps=None, done=True, prefix="", placed=None):
    """段ごとの画像系メモリ（MB）と fps を指定して、ログの行を作る。指定のない段は 110MB・60fps。"""
    gfx, fps, placed, lines = gfx or {}, fps or {}, placed or {}, []
    for i, (count, dist, scale, shot, sway) in enumerate(STAGES):
        lines.append(f"{prefix}[RPW] stage={i} count={count} dist={dist:.2f} scale={scale:.2f} shot={shot} sway={sway}")
        for _ in range(20):
            lines.append(f"{prefix}[RP] fps={fps.get(i, 60)} splats=0 phase=scanning remaining=60.0 area=0.00 "
                         f"footMB={gfx.get(i, 110) + 360} shots=0 misses=0 firing=0 placed={placed.get(i, count)} "
                         f"leftMB=3000 gfxMB={gfx.get(i, 110)} surfaces=0")
    if done:
        lines.append(f"{prefix}[RPW] done")
    return lines


def text(lines):
    return "\n".join(report(read(lines)))


def results(out):
    return "\n".join(line for line in out.splitlines() if line.startswith("RESULT"))


class WallProbeTests(unittest.TestCase):
    def test_flat_run_says_not_reproduced(self):
        out = text(run())
        self.assertIn("RESULT: 再現しなかった", out)
        self.assertNotIn("増えた", results(out))

    def test_memory_jump_names_the_stage_and_what_changed(self):
        out = text(run(gfx={4: 1200, 5: 1200, 6: 1200, 7: 1200, 8: 1200}))
        self.assertIn("RESULT: 4 段目（距離を 1.20 → 0.60m）で画像系のメモリが増えた", out)
        # 上がったままの後ろの段は、新しく増えた段として数えない。
        self.assertNotIn("5 段目（", results(out))

    def test_snapshot_stage_is_named(self):
        out = text(run(gfx={3: 900, 4: 900, 5: 900, 6: 900, 7: 900}))
        self.assertIn("RESULT: 3 段目（撮影を 1 回）で画像系のメモリが増えた", out)

    def test_two_separate_jumps_are_both_named(self):
        out = text(run(gfx={2: 500, 3: 500, 4: 500, 5: 500, 6: 500, 7: 1500}))
        result = results(out)
        self.assertIn("2 段目（枚数を 100 → 285 枚）", result)
        self.assertIn("7 段目（枚数を 285 → 400 枚）", result)

    def test_small_rise_under_the_line_is_not_a_jump(self):
        out = text(run(gfx={4: 300, 5: 300, 6: 300, 7: 300}))
        self.assertIn("RESULT: 再現しなかった", out)

    def test_low_fps_names_the_stage(self):
        out = text(run(fps={6: 35, 7: 35}))
        self.assertIn("6 段目（倍率を 1.15 → 1.30 倍）で fps が 50 を下回った", out)

    def test_sway_stage_is_named(self):
        out = text(run(gfx={8: 1300}, fps={8: 30}))
        self.assertIn("8 段目（壁を左右に揺らす）で画像系のメモリが増えた", results(out))
        self.assertIn("8 段目（壁を左右に揺らす）で fps が 50 を下回った", results(out))

    def test_placed_count_that_differs_from_the_plan_is_reported(self):
        # 段取りどおりの枚数が置けていない回は、読みを誤るので、結果の前に知らせる。
        out = text(run(placed={4: 1}))
        self.assertIn("RESULT: INCOMPLETE（4 段目の置いた枚数が段取りと違う: 285 枚のはずが 1 枚）", results(out))
        self.assertNotIn("INCOMPLETE", results(text(run())))

    def test_old_log_without_sway_field_still_reads(self):
        lines = [line.replace(" sway=0", "") for line in run(gfx={4: 1200, 5: 1200, 6: 1200, 7: 1200, 8: 1200})]
        self.assertIn("4 段目（距離を 1.20 → 0.60m）", results(text(lines)))

    def test_run_without_done_marker_is_incomplete(self):
        out = text(run(done=False))
        self.assertIn("RESULT: INCOMPLETE", out)

    def test_console_prefix_and_broken_rows_are_tolerated(self):
        lines = run(gfx={4: 1200, 5: 1200, 6: 1200, 7: 1200}, prefix="2026-12-15 06:00:00.000 RoomPaint[1:2] ")
        lines.insert(5, "[RP] fps=abc gfxMB=")
        lines.insert(6, "[RPW] stage=x")
        out = text(lines)
        self.assertIn("4 段目（距離を 1.20 → 0.60m）", out)

    def test_each_stage_row_shows_numbers(self):
        out = text(run(gfx={4: 1200, 5: 1200, 6: 1200, 7: 1200}))
        self.assertIn("4 段目: 285 枚・0.60m・1.00 倍 → 画像系 最大 1200MB", out)


if __name__ == "__main__":
    unittest.main()
