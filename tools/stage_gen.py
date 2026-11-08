#!/usr/bin/env python3
"""스테이지 웨이브 생성기: 스테이지마다 "구성"(어떤 잡귀가 어떤 패턴으로 오는지)을 정해 두고,
강도 k 하나로 마릿수·간격을 조절해 game/data/stages/stage_XX.json을 만든다.

  python3 tools/stage_gen.py stage_04 --k 1.3     # 한 스테이지
  python3 tools/stage_gen.py --all                  # STAGE_K에 적힌 강도로 전부 다시 만들기

강도 k: 1.0이 기준. 웨이브 마릿수 × k, 마리 사이 간격 ÷ k.
자동 조정은 tools/tune_stages.py가 k를 바꿔 가며 봇으로 찾는다.
같은 입력이면 항상 같은 결과(난수 시드 고정)라 diff로 추적된다.
"""
from __future__ import annotations

import argparse
import json
import random
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STAGE_DIR = ROOT / "game/data/stages"
LANES = 5

E, H, W, G = "egg_ghost", "honbul", "water_ghost", "geuseundae"

# 스테이지마다 확정된 강도(tune_stages.py가 찾은 값). --all이 이 값으로 만든다.
ROWS = 5   # game/data/balance.json grid.rows와 같아야 함(테스트가 확인)

STAGE_K: dict[str, float] = {
    # 2026-11-08 두 번째 조정(사용자: "끝나면 난이도 재조정까지 진행해줘"): 생성 방식을 바꾼 뒤(무작위 줄을 단계·순번마다 고정 → 강도를 올리면
    # 기존 잡귀는 그대로 + 더 많고 촘촘. 강도를 올렸는데 쉬워지는 역전: 옛 방식 10번 → 새 방식 3번, tools/check_monotonic.py).
    # 목표: 새 수호물 O는 판마다 액막이 1번까지 쓰며 3시드 모두 승리, X는 2판 이상 흔들림(1·2는 배우는 판이라 O 액막이 0).
    # 그다음 봇 8시드에서 7/8 이상 확인 — 이번엔 모두 8/8(잡귀 줄이 파일에 고정돼 시드끼리 차이가 거의 없음).
    "stage_01": 2.0,   # 조정은 3.0까지 통과했지만 튜토리얼 판이라 2.0으로 묶음. 봇 8/8, 액막이 0
    "stage_02": 2.08,  # 장승 없이도 깸(목표 못 맞춤) → O가 깨는 가장 센 값. 봇 8/8, 액막이 0
    "stage_03": 2.62,  # 목표 만족(장승 없으면 흔들림). 봇 8/8, 판마다 액막이 1
    "stage_04": 1.15,  # 청사초롱 없이도 깸(목표 못 맞춤). 봇 8/8, 액막이 1
    "stage_05": 0.9,   # 청사초롱 없이도 깸(목표 못 맞춤). 봇 8/8, 액막이 1
    "stage_06": 1.69,  # 목표 만족(도깨비 없으면 흔들림). 봇 8/8, 액막이 1
    "stage_07": 0.9,   # 목표 만족. 봇 8/8, 액막이 1
    "stage_08": 0.92,  # 목표 만족. 봇 8/8, 액막이 1
    "stage_09": 0.82,  # 목표 만족은 0.78이었고 0.82도 8/8(액막이 0), 0.86은 0/8 — 절벽 바로 앞
    "stage_10": 1.05,  # 목표 만족(보스 판). 봇 8/8, 액막이 1
}

# 구성: 단계(phase) 목록. 각 단계는
#   start: 시작 초, n: 기준 마릿수, gap: 기준 간격(초), mix: 잡귀 순환 목록,
#   lanes: "random" | [줄 번호 순환] , group: 한 번에 같은 줄로 몰려오는 마릿수(무더기)
# intro: 강도와 무관하게 고정인 첫 등장(새 잡귀 소개용) [(초, 잡귀, 줄)]
PLANS: dict[str, dict] = {
    "stage_01": {
        "name": "1. 해질녘 마당", "seed": 1001,
        "intro": [(25, E, 2), (45, E, 2)],
        "phases": [
            {"start": 62, "n": 4, "gap": 10, "mix": [E], "lanes": "random"},
            {"start": 110, "n": 7, "gap": 7, "mix": [E], "lanes": "random"},
            {"start": 196, "n": 10, "gap": 0.8, "mix": [E], "lanes": [0, 1, 2, 3, 4]},
        ],
        "big": [(190, "백귀야행이 몰려온다!")],
    },
    "stage_02": {  # 장승 배우기: 한 줄로 몰려오는 무리 → 벽으로 시간 벌기
        "name": "2. 장승 세우기", "seed": 2002,
        "intro": [(22, E, 2), (38, E, 1)],
        "phases": [
            {"start": 55, "n": 6, "gap": 6, "mix": [E], "lanes": "random"},
            {"start": 105, "n": 9, "gap": 6.0, "mix": [E], "lanes": [1, 3, 0], "group": 3},
            {"start": 186, "n": 16, "gap": 1.5, "mix": [E], "lanes": [2, 0, 4, 1], "group": 4},
        ],
        "big": [(180, "백귀야행이 몰려온다!")],
    },
    "stage_03": {  # 혼불: 빠른 무리가 한 줄로 파고듦 → 벽이 막아 줌
        "name": "3. 혼불 나는 밤", "seed": 3003,
        "intro": [(22, E, 2), (40, H, 2)],
        "phases": [
            {"start": 55, "n": 8, "gap": 6, "mix": [E, H], "lanes": "random"},
            {"start": 120, "n": 15, "gap": 2.0, "mix": [H], "lanes": [1, 3, 0], "group": 5},
            {"start": 192, "n": 25, "gap": 1.0, "mix": [H, H, E, H, H], "lanes": [0, 2, 4, 1, 3], "group": 5},
        ],
        "big": [(186, "혼불 떼가 몰려온다!")],
    },
    "stage_04": {  # 청사초롱 배우기: 혼불 줄몰이 → 감속으로 붙잡기
        "name": "4. 청사초롱 밝히기", "seed": 4004,
        "intro": [(22, E, 2), (36, H, 2)],
        "phases": [
            {"start": 50, "n": 10, "gap": 4, "mix": [H, E, H], "lanes": "random"},
            {"start": 120, "n": 18, "gap": 1.0, "mix": [H], "lanes": [0, 2, 4, 1, 3], "group": 3},
            {"start": 190, "n": 30, "gap": 0.35, "mix": [H, H, E], "lanes": [0, 3, 1, 4, 2]},
        ],
        "big": [(184, "혼불 떼가 몰려온다!")],
    },
    "stage_05": {  # 물귀신: 체력 높은 녀석 + 웅덩이 → 감속으로 오래 붙잡아 녹이기
        "name": "5. 물귀신 오는 밤", "seed": 5005,
        "intro": [(22, E, 2), (40, W, 2)],
        "phases": [
            {"start": 60, "n": 9, "gap": 7, "mix": [H, E, W], "lanes": "random"},
            {"start": 135, "n": 12, "gap": 2.0, "mix": [W, H], "lanes": [1, 3, 0, 4, 2], "group": 2},
            {"start": 196, "n": 24, "gap": 0.5, "mix": [W, H, E, H], "lanes": [0, 2, 4, 1, 3]},
        ],
        "big": [(190, "물귀신이 몰려온다!")],
    },
    "stage_06": {  # 무더기: 한 칸에 겹쳐 오는 잡귀 → 도깨비 한 방
        "name": "6. 도깨비 방망이", "seed": 6006,
        "intro": [(22, E, 2), (38, H, 1)],
        "phases": [
            {"start": 60, "n": 5, "gap": 0.4, "mix": [E, H], "lanes": [2], "group": 5},
            {"start": 90, "n": 6, "gap": 6, "mix": [W, H, E], "lanes": "random"},
            {"start": 125, "n": 12, "gap": 0.5, "mix": [E, H, W], "lanes": [1, 2, 3, 4], "group": 6},
            {"start": 196, "n": 21, "gap": 0.35, "mix": [E, H, W, H], "lanes": [0, 1, 2, 3, 3, 4], "group": 7},
        ],
        "big": [(190, "잡귀 무더기가 몰려온다!")],
    },
    "stage_07": {  # 섞기 1: 세 잡귀가 흩어져 옴, 가끔 무더기
        "name": "7. 안개 낀 골목", "seed": 7007,
        "intro": [(20, E, 2), (34, H, 1)],
        "phases": [
            {"start": 50, "n": 12, "gap": 5, "mix": [E, H, W, H], "lanes": "random"},
            {"start": 125, "n": 12, "gap": 0.5, "mix": [H, E, W], "lanes": [0, 3], "group": 6},
            {"start": 160, "n": 10, "gap": 2.5, "mix": [W, H], "lanes": "random"},
            {"start": 200, "n": 30, "gap": 0.35, "mix": [E, H, W, H, H], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(194, "백귀야행이 몰려온다!")],
    },
    "stage_08": {  # 섞기 2: 물귀신 중심(웅덩이) + 혼불 줄몰이
        "name": "8. 비 오는 밤", "seed": 8008,
        "intro": [(20, W, 2), (40, H, 1)],
        "phases": [
            {"start": 55, "n": 10, "gap": 5, "mix": [W, H, E], "lanes": "random"},
            {"start": 120, "n": 15, "gap": 1.2, "mix": [H], "lanes": [4, 1, 3], "group": 5},
            {"start": 160, "n": 8, "gap": 3, "mix": [W], "lanes": [0, 2, 4, 1, 3]},
            {"start": 205, "n": 30, "gap": 0.4, "mix": [W, H, H, E], "lanes": [1, 3, 0, 2, 4], "group": 2},
        ],
        "big": [(199, "물귀신 떼가 몰려온다!")],
    },
    "stage_09": {  # 섞기 3: 모두 섞인 무더기
        "name": "9. 백귀야행 전야", "seed": 9009,
        "intro": [(20, E, 2), (30, H, 3)],
        "phases": [
            {"start": 45, "n": 14, "gap": 4, "mix": [E, H, W, H], "lanes": "random"},
            {"start": 110, "n": 14, "gap": 0.5, "mix": [W, H, E, H], "lanes": [1, 3], "group": 7},
            {"start": 150, "n": 12, "gap": 2, "mix": [H, W, H], "lanes": "random"},
            {"start": 205, "n": 36, "gap": 0.3, "mix": [E, H, W, H], "lanes": [0, 1, 2, 3, 4, 2], "group": 6},
        ],
        "big": [(199, "백귀야행이 몰려온다!")],
    },
    "stage_10": {  # 보스: 그슨대가 가운데 줄로 혼자 먼저 → 호위 → 마지막 웨이브
        "name": "10. 그슨대", "seed": 10010,
        "intro": [(20, E, 2), (35, H, 1), (60, G, 2)],
        "phases": [
            {"start": 75, "n": 10, "gap": 4, "mix": [H, E, W], "lanes": "random"},
            {"start": 130, "n": 10, "gap": 0.5, "mix": [E, H], "lanes": [0, 4], "group": 5},
            {"start": 205, "n": 24, "gap": 0.4, "mix": [H, W, E, H], "lanes": [0, 1, 3, 4, 2], "group": 3},
        ],
        "big": [(55, "그슨대가 나타났다!"), (199, "마지막 백귀야행!")],
    },
}


def _pick(seed: int, phase: int, i: int) -> random.Random:
    """단계·순번마다 따로 고정된 난수. 강도 k로 마릿수가 바뀌어도 i번째 잡귀의 줄·흔들림은 그대로다."""
    return random.Random(f"{seed}-{phase}-{i}")


def build(stage_id: str, k: float, legacy: bool = False) -> dict:
    """legacy=True: 2026-11-08 이전 방식(비교 측정용) — 무작위 줄은 게임이 실행 중 RNG로 뽑고, 흔들림도 차례로 뽑아서
    마릿수가 하나만 바뀌어도 뒤의 모든 잡귀 줄이 뒤섞였다(강도를 올렸는데 쉬워지는 원인)."""
    plan = PLANS[stage_id]
    rng = random.Random(plan["seed"])
    events: list[tuple[float, str, int | None]] = [(t, s, l) for t, s, l in plan["intro"]]
    for pi, ph in enumerate(plan["phases"]):
        n = max(1, round(ph["n"] * k))
        gap = ph["gap"] / k
        group = ph.get("group", 1)
        lanes = ph["lanes"]
        t = float(ph["start"])
        for i in range(n):
            spirit = ph["mix"][i % len(ph["mix"])]
            pick = rng if legacy else _pick(plan["seed"], pi, i)
            if lanes == "random":
                # 새 방식: 무더기 단위로 줄을 고정해 파일에 적음(게임 RNG를 안 씀)
                lane = None if legacy else _pick(plan["seed"], pi, i // group).randrange(ROWS)
            else:
                lane = lanes[(i // group) % len(lanes)]
            # 무더기는 같은 줄에 거의 동시에(0.3초 안), 무더기 사이는 gap × group
            jitter = pick.uniform(0.0, 0.3) if group > 1 else 0.0
            events.append((round(t + jitter, 1), spirit, lane))
            if group > 1 and (i + 1) % group != 0:
                continue
            t += gap * group if group > 1 else gap
    events.sort(key=lambda e: e[0])
    spawns = []
    for t, s, l in events:
        e = {"time": t, "spirit": s}
        if l is not None:
            e["lane"] = l
        spawns.append(e)
    return {
        "id": stage_id,
        "name": plan["name"],
        "seed": plan["seed"],
        "big_waves": [{"time": t, "label": label} for t, label in plan["big"]],
        "spawns": spawns,
    }


def write(stage_id: str, k: float, legacy: bool = False) -> Path:
    data = build(stage_id, k, legacy)
    path = STAGE_DIR / f"{stage_id}.json"
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    return path


def main() -> None:
    p = argparse.ArgumentParser()
    p.add_argument("stage", nargs="?")
    p.add_argument("--k", type=float, default=None)
    p.add_argument("--all", action="store_true")
    a = p.parse_args()
    if a.all:
        for sid, k in STAGE_K.items():
            print(write(sid, k))
    else:
        print(write(a.stage, a.k if a.k is not None else STAGE_K.get(a.stage, 1.0)))


if __name__ == "__main__":
    main()
