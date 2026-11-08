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


class StageGenTest(unittest.TestCase):
    def test_random_lanes_stable_when_k_grows(self):
        """2026-11-08: 강도 k를 바꾸면 무작위 줄이 통째로 뒤섞여 '세게 했는데 쉬워지는' 일이 있었다.
        이제 i번째 잡귀의 줄은 k와 무관하고, 줄은 파일에 적힌다(게임 RNG를 안 씀)."""
        import stage_gen
        for st in stage_gen.PLANS:
            plan = stage_gen.PLANS[st]
            for pi, ph in enumerate(plan["phases"]):
                if ph["lanes"] != "random":
                    continue
                small = round(ph["n"] * 1.0)
                lanes_small = [stage_gen._pick(plan["seed"], pi, i // ph.get("group", 1)).randrange(stage_gen.ROWS) for i in range(small)]
                lanes_big = [stage_gen._pick(plan["seed"], pi, i // ph.get("group", 1)).randrange(stage_gen.ROWS) for i in range(round(ph["n"] * 1.5))]
                self.assertEqual(lanes_big[:small], lanes_small, f"{st} 단계 {pi}")
            for e in stage_gen.build(st, 1.0)["spawns"]:
                self.assertIn("lane", e, f"{st}: 모든 잡귀의 줄이 파일에 적힘")

    def test_rows_matches_balance(self):
        import json
        import stage_gen
        bal = json.loads((Path(__file__).resolve().parents[2] / "game/data/balance.json").read_text(encoding="utf-8"))
        self.assertEqual(stage_gen.ROWS, bal["grid"]["rows"])


if __name__ == "__main__":
    unittest.main()
