"""tools/tune_stages.py 결과 읽기 테스트. 실행: python3 -m unittest discover -s tools/tests"""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import tune_stages  # noqa: E402


class ParseTest(unittest.TestCase):
    def test_lost_runs_with_negative_zero_are_kept(self):
        """담장을 넘은 판은 거리가 -0.0으로 찍힌다. 이걸 빠뜨리면 진 판이 사라져 판정이 틀린다(2026-11-07 실제 버그)."""
        out = ("stage_05 청사초롱O:  [패 액막이3 최근접-0.0 부적0]  [승 액막이0 최근접2.0 부적75]  [패 액막이5 최근접-0.0 부적0]\n"
               "stage_05 청사초롱X:  [패 액막이5 최근접-0.0 부적75]  [패 액막이5 최근접-0.0 부적25]  [승 액막이1 최근접0.0 부적0]\n")
        res = tune_stages.parse("stage_05", out)
        self.assertEqual(len(res["O"]), 3)
        self.assertEqual(len(res["X"]), 3)
        self.assertFalse(res["O"][0][0], "첫 판은 패배")
        ok, _ = tune_stages.judge("stage_05", res)
        self.assertFalse(ok, "O에서 진 판이 있으면 목표 실패")

    def test_judge_passes_when_new_guardian_matters(self):
        # 2026-11-08 목표: O는 판마다 액막이 1번까지 허용, X는 지거나 액막이 2번이면 흔들림
        res = {"O": [(True, 1, 0.5, 100), (True, 0, 3.0, 100), (True, 1, 0.8, 50)],
               "X": [(True, 2, 0.0, 50), (False, 2, -0.0, 0), (True, 1, 3.0, 10)]}
        ok, _ = tune_stages.judge("stage_04", res)
        self.assertTrue(ok)

    def test_x_using_one_amakki_is_not_shaken(self):
        res = {"O": [(True, 0, 3.0, 100)] * 3, "X": [(True, 1, 0.0, 50), (False, 2, -0.0, 0), (True, 0, 3.0, 10)]}
        ok, _ = tune_stages.judge("stage_04", res)
        self.assertFalse(ok, "X가 1판만 흔들림(액막이 1번은 O에도 허용되는 수준)")

    def test_learning_stages_allow_no_amakki(self):
        res = {"O": [(True, 1, 0.5, 100)] * 3, "X": [(False, 2, -0.0, 0)] * 3}
        ok, _ = tune_stages.judge("stage_02", res)
        self.assertFalse(ok, "배우는 판은 O도 액막이 없이 깨야 함")


if __name__ == "__main__":
    unittest.main()
