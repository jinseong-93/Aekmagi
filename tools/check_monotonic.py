#!/usr/bin/env python3
"""강도 k를 올리면 실제로 어려워지는지(단조) 확인: 스테이지마다 k를 몇 단계로 바꿔 봇 점수를 재고,
k를 올렸는데 점수가 내려간 '역전' 수를 센다. 점수 = 진 판 × 3 + 쓴 액막이 수(시드 3개).

  python3 tools/check_monotonic.py stage_03 stage_07            # 지금 생성 방식
  python3 tools/check_monotonic.py --legacy stage_03            # 2026-11-08 이전 방식(비교)
주의: 스테이지 파일을 시험값으로 덮어쓰고 끝나면 STAGE_K 값으로 되돌린다. 저장소 복사본에서 돌리는 걸 권장.
"""
from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import stage_gen  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
GODOT = os.environ.get("GODOT", "/opt/godot/Godot_v4.7.2-stable_linux.x86_64")
PROBE = re.compile(r"PROBE \S+ score=(\d+)")
MULTS = [0.8, 0.9, 1.0, 1.1, 1.2, 1.3]


def probe(stage_id: str) -> int:
    out = subprocess.run([GODOT, "--headless", "--path", str(ROOT / "game"), "-s", "res://tests/bots/difficulty_probe.gd", "--", stage_id],
                         capture_output=True, text=True, timeout=900).stdout
    m = PROBE.search(out)
    if not m:
        raise RuntimeError(f"{stage_id}: 측정 실패\n{out[-500:]}")
    return int(m.group(1))


def inversions(scores: list[int]) -> int:
    """k 순서대로의 점수에서, 앞(약한 k)보다 뒤(센 k)가 낮은 쌍의 수(이웃끼리만)."""
    return sum(1 for a, b in zip(scores, scores[1:]) if b < a)


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("stages", nargs="+")
    p.add_argument("--legacy", action="store_true")
    a = p.parse_args()
    total = 0
    for st in a.stages:
        base = stage_gen.STAGE_K[st]
        scores = []
        for m in MULTS:
            stage_gen.write(st, base * m, a.legacy)
            scores.append(probe(st))
        inv = inversions(scores)
        total += inv
        print(f"{st} k={base} {'옛' if a.legacy else '새'} 점수 {scores} 역전 {inv}", flush=True)
        stage_gen.write(st, base)   # 원래대로
    print(f"합계 역전 {total}")


if __name__ == "__main__":
    main()
