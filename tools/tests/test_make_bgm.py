"""배경음 합성기: 같은 입력이면 같은 소리, 이음새 없이 반복, 클리핑·음량 이상 없음. 2026-11-08"""
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import make_bgm  # noqa: E402


class MakeBgmTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.x = make_bgm.render()

    def test_checks_pass(self):
        self.assertEqual(make_bgm.check(self.x), [])

    def test_length_is_whole_bars(self):
        self.assertEqual(len(self.x), int(make_bgm.SR * make_bgm.BAR * make_bgm.BARS))

    def test_melody_in_scale_and_inside_loop(self):
        scale = {"G", "A", "C", "D", "E"}   # 평조 5음
        for bar, pos, note, dur, _ in make_bgm.MELODY:
            self.assertIn(note[0], scale, note)
            self.assertLessEqual(pos + dur, 12, f"{bar}마디 {pos}: 마디를 넘음")
            self.assertLess(bar, make_bgm.BARS)
        self.assertEqual(make_bgm.MELODY[-1][2][0], "G", "끝은 으뜸음(솔)으로 — 처음으로 자연스럽게 돌아감")

    def test_deterministic(self):
        self.assertTrue(np.array_equal(self.x, make_bgm.render()))


if __name__ == "__main__":
    unittest.main()
