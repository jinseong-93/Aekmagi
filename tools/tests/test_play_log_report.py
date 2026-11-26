import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import play_log_report as plr  # noqa: E402


class PlayLogReportTest(unittest.TestCase):
    def _write(self, d: Path, name: str, recs: list) -> Path:
        p = d / f"{name}.jsonl"
        p.write_text("\n".join(json.dumps(r) for r in recs) + "\n잘못된 줄\n", encoding="utf-8")
        return p

    def test_per_stage_counts_and_first_win(self):
        with tempfile.TemporaryDirectory() as t:
            d = Path(t)
            a = self._write(d, "민수", [
                {"stage": "stage_05", "result": "lose", "breach_by": "honbul", "breach_row": 1, "play_sec": 90, "amakki": [[50.0, 1]]},
                {"stage": "stage_05", "result": "retry", "play_sec": 20},
                {"stage": "stage_05", "result": "win", "play_sec": 150, "ff_sec": 30, "first_placed": ["talisman_stand", "haetae"]},
                {"stage": "stage_06", "result": "quit", "play_sec": 10},
            ])
            b = self._write(d, "지영", [{"stage": "stage_05", "result": "win", "play_sec": 120}])
            recs = plr.load([a, b])
            self.assertEqual(len(recs), 5, "깨진 줄은 건너뜀")
            rows = {r["stage"]: r for r in plr.stage_rows(recs)}
            s5 = rows["stage_05"]
            self.assertEqual(s5["tries"], 4)
            self.assertEqual((s5["win"], s5["lose"], s5["retry"]), (2, 1, 1))
            self.assertAlmostEqual(s5["first_win"], 2.0, "민수 3번째, 지영 1번째 → 평균 2")
            self.assertIn("honbul×1", s5["lose_by"])
            self.assertIn("2줄×1", s5["lose_row"], "줄은 1부터 셈")
            self.assertTrue(s5["amakki"].startswith("1/3"))
            self.assertEqual(plr.where_stopped(recs), ["민수: stage_06 (quit)"])
            out = plr.report(recs)
            self.assertIn("| stage_05 | 4 |", out)


if __name__ == "__main__":
    unittest.main()
