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

    def test_tense_track(self):
        """긴장 곡(2026-11-09): 수치 검사 통과, 원래 곡보다 빠르고(장단이 짧음) 북·장구가 촘촘, 라(A) 중심 계면조."""
        x = make_bgm.render("yard_tense")
        self.assertEqual(make_bgm.check(x), [])
        self.assertLess(make_bgm.TRACKS["yard_tense"]["eighth"], make_bgm.TRACKS["yard"]["eighth"])
        self.assertGreater(len(make_bgm.TENSE_JANGGU), len(make_bgm.JANGGU))
        for bar, pos, note, dur, _ in make_bgm.TENSE_MELODY:
            self.assertIn(note[0], {"A", "C", "D", "E"}, note)
            self.assertLessEqual(pos + dur, 12)
        self.assertEqual(make_bgm.TENSE_MELODY[-1][2][0], "A", "라로 끝나 처음으로 돌아감")

    def test_yard_tracks(self):
        """마당별 곡·우두머리 곡(2026-11-26): 모두 수치 검사 통과, 마디 안, 5음 안, 긴장·우두머리 곡은 평소 곡보다 빠름."""
        for name in ("shrine", "shrine_tense", "palace", "palace_tense", "boss"):
            t = make_bgm.TRACKS[name]
            x = make_bgm.render(name)
            self.assertEqual(make_bgm.check(x), [], name)
            self.assertEqual(len(x), int(make_bgm.SR * make_bgm.loop_sec(name)), name)
            for bar, pos, note, dur, _ in t["melody"]:
                self.assertIn(note[0], {"G", "A", "C", "D", "E"}, f"{name} {note}")
                self.assertLessEqual(pos + dur, 12, f"{name} {bar}마디")
                self.assertLess(bar, make_bgm.bars(name), name)
        for y in ("shrine", "palace"):
            self.assertLess(make_bgm.TRACKS[y + "_tense"]["eighth"], make_bgm.TRACKS[y]["eighth"])
        self.assertLess(make_bgm.TRACKS["boss"]["eighth"], make_bgm.TRACKS["yard"]["eighth"])

    def test_deterministic(self):
        self.assertTrue(np.array_equal(self.x, make_bgm.render()))


if __name__ == "__main__":
    unittest.main()
