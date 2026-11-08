#!/usr/bin/env python3
"""스테이지 강도 자동 조정: tools/stage_gen.py로 강도 k를 바꿔 가며 스테이지를 만들고,
봇 비교(tests/bots/tune_report.gd)로 목표를 만족하는 가장 센 k를 찾는다.

목표(STATUS "최근 결정" 2026-11-07 "새 수호물이 꼭 필요하게" + 2026-11-08 "난이도 올리기 바로 진행해줘"):
  - 새 수호물 O: 시드 3개 모두 승리, 액막이는 판마다 최대 1번(봇은 부적을 다 줍는 강한 플레이어라 한 번은 몰리게)
  - 새 수호물 X: 시드 3개 중 2개 이상에서 패배하거나 액막이를 2번 다 씀
  - 1·2스테이지(배우는 판): O는 액막이 없이 승리. 2스테이지 X는 1개 이상만 흔들리면 됨

  GODOT=/path/to/godot python3 tools/tune_stages.py stage_04 --ks 0.8 1.0 1.2 1.4
결과 표를 출력하고, 목표를 만족한 가장 센 k로 스테이지 파일을 남긴다(없으면 원래 k로 되돌림).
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
LEARNING_STAGES = ("stage_01", "stage_02")
O_MAX_AMAKKI = 1   # 새 수호물을 쓴 봇도 판마다 이만큼까지는 액막이를 써도 됨
RUN = re.compile(r"\[(승|패) 액막이(\d+) 최근접(-?[\d.]+) 부적(-?\d+)\]")  # 담장을 넘으면 거리가 -0.0


def parse(stage_id: str, out: str) -> dict[str, list[tuple[bool, int, float, int]]]:
    res: dict[str, list] = {}
    for line in out.splitlines():
        if not line.startswith(stage_id):
            continue
        mode = "O" if "O:" in line.split("  ")[0] else "X"
        res[mode] = [(w == "승", int(e), float(c), int(t)) for w, e, c, t in RUN.findall(line)]
    return res


def report(stage_id: str) -> dict[str, list[tuple[bool, int, float, int]]]:
    out = subprocess.run([GODOT, "--headless", "--path", str(ROOT / "game"), "-s", "res://tests/bots/tune_report.gd", "--", stage_id],
                         capture_output=True, text=True, timeout=900).stdout
    return parse(stage_id, out)


def judge(stage_id: str, res: dict) -> tuple[bool, str]:
    o = res.get("O", [])
    x = res.get("X", [])
    learning = stage_id in LEARNING_STAGES
    o_max = 0 if learning else O_MAX_AMAKKI
    o_ok = bool(o) and all(win and em <= o_max for win, em, _, _ in o)
    shaken = sum(1 for win, em, _, _ in x if (not win) or em > (0 if learning else O_MAX_AMAKKI))
    if stage_id == "stage_01" or not x:
        return o_ok, f"O {'통과' if o_ok else '실패'}"
    need = 1 if stage_id == "stage_02" else 2
    return o_ok and shaken >= need, f"O {'통과' if o_ok else '실패'} / X 흔들림 {shaken}/3 (필요 {need})"


def fmt(runs: list) -> str:
    return " ".join(f"[{'승' if w else '패'} 비{e} {c:.1f} {t}]" for w, e, c, t in runs)


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("stage")
    p.add_argument("--ks", type=float, nargs="+", default=[0.8, 1.0, 1.2, 1.4, 1.6])
    a = p.parse_args()
    best = None
    fallback = None  # 목표는 못 맞췄지만 "새 수호물 O"는 액막이 없이 깨는 가장 센 k
    for k in a.ks:
        stage_gen.write(a.stage, k)
        res = report(a.stage)
        ok, why = judge(a.stage, res)
        print(f"k={k:.2f}  {'OK ' if ok else '-- '} {why}\n   O {fmt(res.get('O', []))}\n   X {fmt(res.get('X', []))}", flush=True)
        if ok:
            best = k
        o = res.get("O", [])
        o_max = 0 if a.stage in LEARNING_STAGES else O_MAX_AMAKKI
        if len(o) == 3 and all(w and e <= o_max for w, e, _, _ in o):
            fallback = k
    if best is not None:
        final, why = best, "목표 만족"
    elif fallback is not None:
        final, why = fallback, "목표 못 맞춤 → O가 (허용 액막이 안에서) 깨는 가장 센 값"
    else:
        final, why = stage_gen.STAGE_K.get(a.stage, 1.0), "못 찾음(원래 값 유지)"
    stage_gen.write(a.stage, final)
    print(f"→ {a.stage}: {why} k={final}")


if __name__ == "__main__":
    main()
