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
D, Y, B, I = "dueoksini", "yagwanggwi", "bulgasari", "imugi"   # 마당 2(2026-11-09)
K, F, P, J = "gumiho", "hwama", "yeoksin", "daejeok"           # 마당 3(2026-11-26)

# 스테이지마다 확정된 강도(tune_stages.py가 찾은 값). --all이 이 값으로 만든다.
ROWS = 5   # game/data/balance.json grid.rows와 같아야 함(테스트가 확인)

STAGE_K: dict[str, float] = {
    # 2026-11-08 난이도 근본 손보기(사용자: "장승 계속 짖고있으면 걍 너무. 쉽게 꺠지네") 뒤 다시 조정:
    # 잡귀 무는 힘 2.5배·장승 50/30초 + 봇 두 전략(골고루·장승 도배) 중 잘한 쪽 기준(tune_stages.py, 옛 값의 1~4배 7단계).
    # 목표: 새 수호물 O는 판마다 액막이 1번까지 쓰며 3시드 모두 승리, X는 지면 흔들림(1·2는 배우는 판이라 O 액막이 0).
    "stage_01": 2.1,   # 배우는 판(장승 없음). 2026-11-11 44마리·백귀야행 135초로(봇 8/8·액막이 0). 예전 3.0은 65마리·175초
    "stage_02": 1.23,   # 목표 만족(1.52부터 실패). 장승 없으면 흔들림
    "stage_03": 1.42,   # 2027-01-01 1.82(90마리, 1분에 27.5마리 — 다른 판의 1.5~2배) → 1.2(60마리, 사용자: "3라부터 너무 어렵고 손이 바쁜것같다") → 2027-01-02 1.42(70마리, 사용자: "70마리정도로 정정하자"). 사람 흉내 봇 보통 1/1/4/2/2 → 2/2/1/1/3, 처음 하는 사람 X/1/1/1/7 → 3/3/5/4/3
    "stage_04": 0.85,   # 목표 만족 — 청사초롱 없으면 3판 중 2판 흔들림(처음으로!)
    "stage_05": 0.95,   # 2027-01-02 1.09(51마리) → 0.95(45마리) (사용자: "5판부터" — 사람 흉내 봇 보통 7/8/3/7로 막힘). 보통 2/1/1/4/1, 처음 하는 사람 X/7/7/X/8. 청사초롱 없는 빠른 봇도 깸 — required_cards.md에서도 5판의 꼭 필요한 카드는 장승뿐이었음
    "stage_06": 0.85,   # 2026-11-27 무더기에 물귀신을 더해 도깨비가 꼭 필요하게 한 뒤 1.0은 5/8 → 0.85(8/8, 도깨비 없으면 0/3)
    "stage_07": 0.65,   # 목표 못 맞춤(섞기 판 — 막히는 건 무더기가 아님). 무더기 1.5배 뒤 0.86부터 실패
    "stage_08": 0.6,   # 목표 못 맞춤(섞기 판). 무더기 1.5배 뒤 0.74부터 실패
    "stage_09": 0.5,   # 목표 못 맞춤(섞기 판). 무더기 1.5배 뒤 0.70부터 실패. 2026-11-27 초반 혼불을 두 줄로 바꾼 뒤 0.56은 5/8 → 0.5(8/8)
    "stage_10": 1.2,   # 2026-11-19 보스 판 손본 뒤에도 1.2(8/8, 액막이 6/8). 1.1은 액막이 0/8·1.35는 1/8로 들쭉날쭉하지만 셋 다 8/8 승
    # 마당 2(2026-11-09): 봇 두 전략 중 잘한 쪽, 출진 준비 추천 카드로 조정(tune_stages.py, 0.25~1.0 7단계)
    "stage_11": 0.6,   # 빈 시간 맞추기 뒤 0.7은 3/8 → 0.6(8/8)
    "stage_12": 0.7,   # 빈 시간 맞추기 뒤 1.0은 6/8 → 0.7(8/8). 2026-11-27 엄나무가 꼭 필요하게 해 보다 되돌림(물귀신은 세게 물지 않아 가시 벽이 꼭 필요해지기 전에 판이 너무 어려워짐 — 엄나무는 13판에서 꼭 필요)
    "stage_13": 0.7,   # 목표 못 맞춤. 0.85 실패·1.0 통과 역전 → 아래쪽 안전한 값. 2026-11-27 엄나무가 꼭 필요하게 해 보다 되돌림(꼭 필요하게 하면 사람 흉내 봇 "보통"이 3명 모두 막힘 — 엄나무는 18판에서 꼭 필요)
    "stage_14": 0.85,   # 목표 만족(체가 꼭 필요). 1.0부터 실패
    "stage_15": 0.85,   # 목표 만족(체가 꼭 필요). 0.7 실패 역전 — 8시드로 확인
    "stage_16": 0.55,   # 2026-11-20 끝 무더기를 빠른 잡귀로 바꾼 뒤 0.45 → 0.55(8/8, 판마다 액막이 1번). 0.7은 0/8
    "stage_17": 0.55,   # 2026-11-10 소금 피해 90·불가사리 체력 700 뒤 0.45는 액막이 없이 깸(최근접 4.1칸) → 0.55(8/8, 판마다 액막이 1번)
    "stage_18": 0.25,   # 빈 시간 맞추기 뒤 0.35는 0/8 → 0.25. 2026-11-10 앞·가운데 채운 뒤에도 0.25(8/8, 판마다 액막이 1번)
    "stage_19": 0.3,   # 2026-11-10 소금 피해 90·불가사리 체력 700 뒤 0.25 → 0.3(8/8, 액막이 0). 0.35는 3/8
    "stage_20": 0.85,   # 2026-11-17 보스 판 손본 뒤(이무기 115초·체력 3000, 마지막 무더기 빠른 잡귀) 8시드 8/8·액막이 5/8. 1.0은 6/8
    # 마당 3(2026-11-26 사용자: "능력이랑 데이터부터 진행해주고 현재 기준으로 마당3도 구현해줘"): 플레이테스트 전 임시 강도.
    # 봇 두 전략 중 잘한 쪽·출진 준비 추천 카드로 8시드 모두 깨는 가장 센 값(아래 주석). 플레이테스트 뒤 1~20판과 함께 다시 맞춤
    "stage_21": 0.5,
    "stage_22": 0.6,
    "stage_23": 0.5,
    "stage_24": 0.55,
    "stage_25": 0.55,
    "stage_26": 0.5,   # 2026-11-27 방상시가 위아래 줄까지 보게 된 뒤 0.35 → 0.5(8/8, 0.6은 6/8)
    "stage_27": 0.6,
    "stage_28": 0.4,   # 2026-11-27 방상시 위아래 줄 뒤 0.3 → 0.4(8/8, 처음 값으로)
    "stage_29": 0.3,   # 2026-11-26 구미호 규칙 뒤 0.4 → 0.3(8/8). 2026-11-27 방상시 위아래 줄 뒤에도 0.4는 1/8이라 0.3 그대로
    "stage_30": 0.6,   # 2026-11-27 방상시 위아래 줄 뒤 0.5 → 0.6(8/8, 처음 값으로)
    # 도전 판(2026-11-26 사용자: 별 쓸모 "도전 판 열기"): 마당을 모두 지키고 그 마당 별 20개로 열림. 봇이 8시드 모두 깨는 가장 센 값
    "challenge_01": 0.5,   # 8시드 8/8·액막이 0(0.6은 2/8)
    "challenge_02": 0.6,   # 8/8·판마다 액막이 1번(0.4는 7/8 역전)
    "challenge_03": 0.22,   # 2026-11-26 구미호 규칙 뒤 0.3 → 0.22(8/8·액막이 0, 게임 약 450초). 2026-11-27 방상시 위아래 줄 뒤 0.26도 8/8이나 게임 670초(실제 6분 넘음)라 그대로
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
            # 2026-11-11 줄이고 당김(사용자: "1라운드가 너무 루즈한것같은데? 배귀야행이 너무 늦게 나온느것같아 전체 웨이브가 62마리였던것같은데
            # 한 40~45 사이로 하고 백귀야행이 더 빨리 나와도 될것같아"): 65마리·백귀야행 175초 → 44마리·135초.
            # 초반 잡귀는 가운데 줄(2·1·3)부터 — 아무 줄에나 흩어져 오면 걸개·해태만으로는 방어가 얇게 퍼져서
            # 백귀야행을 당기면 봇이 못 깼음(135초 0/8). 가운데 줄부터면 135초에도 8/8·액막이 0. 120초는 0/8
            {"start": 58, "n": 4, "gap": 8, "mix": [E], "lanes": [2, 1, 3]},
            {"start": 92, "n": 6, "gap": 6, "mix": [E], "lanes": [1, 3, 2, 0, 4]},
            {"start": 141, "n": 10, "gap": 0.8, "mix": [E], "lanes": [0, 1, 2, 3, 4]},
        ],
        "big": [(135, "백귀야행이 몰려온다!")],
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
    # 2026-11-08 6~9 무더기 크기 1.5배: 5~7마리는 장승+공격수로 막혀 도깨비가 필요 없었음(실험: 6스테이지 1.5배면 도깨비 없이 3판 모두 짐)
    "stage_06": {  # 무더기: 한 칸에 겹쳐 오는 잡귀 → 도깨비 한 방
        "name": "6. 도깨비 방망이", "seed": 6006,
        "intro": [(22, E, 2), (38, H, 1)],
        "phases": [
            {"start": 60, "n": 5, "gap": 0.4, "mix": [E, H], "lanes": [2], "group": 8},
            {"start": 90, "n": 6, "gap": 6, "mix": [W, H, E], "lanes": "random"},
            # 2026-11-27 사용자: "두 가지 다 진행해줘" — 판마다 꼭 필요한 수호물 재기(tests/bots/required_cards.md) 뒤: 무더기에 물귀신(체력 많음)을 더해 도깨비 한 방이 꼭 필요하게
            {"start": 125, "n": 12, "gap": 0.5, "mix": [W, E, W], "lanes": [1, 2, 3, 4], "group": 9},
            {"start": 196, "n": 21, "gap": 0.35, "mix": [W, H, W, E], "lanes": [0, 1, 2, 3, 3, 4], "group": 10},
        ],
        "big": [(190, "잡귀 무더기가 몰려온다!")],
    },
    "stage_07": {  # 섞기 1: 세 잡귀가 흩어져 옴, 가끔 무더기
        "name": "7. 안개 낀 골목", "seed": 7007,
        "intro": [(20, E, 2), (34, H, 1)],
        "phases": [
            {"start": 50, "n": 12, "gap": 5, "mix": [E, H, W, H], "lanes": "random"},
            {"start": 125, "n": 12, "gap": 0.5, "mix": [H, E, W], "lanes": [0, 3], "group": 9},
            {"start": 160, "n": 10, "gap": 2.5, "mix": [W, H], "lanes": "random"},
            {"start": 200, "n": 30, "gap": 0.35, "mix": [E, H, W, H, H], "lanes": [0, 2, 4, 1, 3], "group": 4},
        ],
        "big": [(194, "백귀야행이 몰려온다!")],
    },
    "stage_08": {  # 섞기 2: 물귀신 중심(웅덩이) + 혼불 줄몰이
        "name": "8. 비 오는 밤", "seed": 8008,
        "intro": [(20, W, 2), (40, H, 1)],
        "phases": [
            {"start": 55, "n": 10, "gap": 5, "mix": [W, H, E], "lanes": "random"},
            {"start": 120, "n": 15, "gap": 1.2, "mix": [H], "lanes": [4, 1, 3], "group": 8},
            {"start": 160, "n": 8, "gap": 3, "mix": [W], "lanes": [0, 2, 4, 1, 3]},
            {"start": 205, "n": 30, "gap": 0.4, "mix": [W, H, H, E], "lanes": [1, 3, 0, 2, 4], "group": 3},
        ],
        "big": [(199, "물귀신 떼가 몰려온다!")],
    },
    "stage_09": {  # 섞기 3: 모두 섞인 무더기
        "name": "9. 백귀야행 전야", "seed": 9009,
        "intro": [(20, E, 2), (30, H, 3)],
        "phases": [
            # 2026-11-27 초반 혼불을 두 줄로(사용자: "세 가지 모두 진행해줘" — 사람 흉내 봇은 익숙한 사람도 3명 중 2명이 막힘:
            # 30·52·66초 혼불이 서로 다른 줄로 와 장승 다시 놓기 30초가 못 따라감). 혼불은 4마리 중 1마리, 줄은 3·1번째부터
            {"start": 45, "n": 14, "gap": 4, "mix": [E, H, W, E], "lanes": [3, 1, 2, 3, 1]},
            {"start": 110, "n": 14, "gap": 0.5, "mix": [W, H, E, H], "lanes": [1, 3], "group": 6},  # 2026-11-08 7→4(하늘 부적 없이 못 막음) → 6(도깨비가 꼭 필요하게 무더기 1.5배)
            {"start": 150, "n": 12, "gap": 2, "mix": [H, W, H], "lanes": "random"},
            {"start": 205, "n": 36, "gap": 0.3, "mix": [E, H, W, H], "lanes": [0, 1, 2, 3, 4, 2], "group": 4},  # 6→3 → 4 (같은 이유)
        ],
        "big": [(199, "백귀야행이 몰려온다!")],
    },
    "stage_10": {  # 보스: 그슨대가 가운데 줄로 → 호위 → 마지막 웨이브. 2026-11-08 하늘 부적을 없앤 뒤 60초엔 아직 막을 화력이 안 돼 130초로 늦춤
        # 2026-11-19 손봄(사용자: "10판 보스 손보기 진행해줘" — 20판과 같은 문제): 전엔 그슨대 전 130초 동안 달걀귀신만 드문드문
        # (처음 2분 평균 1.6마리)이라 방어가 다 갖춰졌고, 봇이 액막이 없이 담장 3.1칸 밖에서 깼으며, 마지막 무더기의 물귀신과
        # 커진 그슨대를 75초 깎기만 했음. → 그슨대 전에 가벼운 잡귀(달걀귀신·혼불) 8마리, 마지막 무더기는 빠른 잡귀 30마리
        # (물귀신은 가운데 단계에만). 그슨대 수치는 그대로(커지는 상한 1.5배도 해 봤지만 결과가 같았음)
        "name": "10. 그슨대", "seed": 10010, "hold_until": 130,
        "intro": [(20, E, 2), (35, H, 1), (130, G, 2)],
        "phases": [
            {"start": 50, "n": 8, "gap": 9, "mix": [E, H, E], "lanes": "random"},
            {"start": 145, "n": 10, "gap": 4, "mix": [H, E, W], "lanes": "random"},
            {"start": 130, "n": 10, "gap": 0.5, "mix": [E, H], "lanes": [0, 4], "group": 5},
            {"start": 205, "n": 30, "gap": 0.4, "mix": [H, E, H, E], "lanes": [0, 1, 3, 4, 2], "group": 3},
        ],
        "big": [(125, "그슨대가 나타났다!"), (199, "마지막 백귀야행!")],
    },
    # ---------------- 마당 2 "산속 서낭당" (2026-11-09, 사용자: "5번까지 쭉 진행해줘") ----------------
    # 짝: 엄나무(12) ↔ 두억시니(13) / 체(14) ↔ 야광귀(15) / 소금 단지(16) ↔ 불가사리(17) / 18·19 섞기 / 20 이무기
    "stage_11": {  # 새 마당 익히기: 마당 1 잡귀를 섞어 산길에서
        "name": "11. 서낭당 고갯길", "seed": 11011, "yard": "shrine",
        "intro": [(20, E, 2), (34, H, 1)],
        "phases": [
            {"start": 50, "n": 12, "gap": 5, "mix": [E, H, W], "lanes": "random"},
            {"start": 125, "n": 12, "gap": 0.5, "mix": [E, W, H], "lanes": [1, 3], "group": 6},
            {"start": 200, "n": 24, "gap": 0.4, "mix": [E, H, W, H], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(194, "고갯길에 잡귀가 몰려온다!")],
    },
    "stage_12": {  # 엄나무 배우기: 단단하고 세게 무는 물귀신 떼가 한 줄씩 → 가시 울타리로 버티며 깎기
        "name": "12. 가시 울타리", "seed": 12012, "yard": "shrine",
        "intro": [(20, W, 2), (36, E, 1)],
        "phases": [
            {"start": 55, "n": 8, "gap": 6, "mix": [W, E], "lanes": "random"},
            {"start": 120, "n": 12, "gap": 1.0, "mix": [W, W, E], "lanes": [1, 3, 2], "group": 4},
            {"start": 200, "n": 22, "gap": 0.45, "mix": [W, E, H], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(194, "물귀신 떼가 몰려온다!")],
    },
    "stage_13": {  # 두억시니: 장승을 금방 부수는 장사 → 엄나무 가시로
        "name": "13. 두억시니 장사", "seed": 13013, "yard": "shrine",
        "intro": [(22, E, 2), (40, D, 2)],
        "phases": [
            {"start": 60, "n": 10, "gap": 6, "mix": [E, D, H], "lanes": "random"},
            {"start": 130, "n": 6, "gap": 8, "mix": [D], "lanes": [1, 3, 0, 4]},
            {"start": 200, "n": 22, "gap": 0.5, "mix": [E, D, W, H], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "두억시니가 몰려온다!")],
    },
    "stage_14": {  # 체 배우기: 혼불 줄몰이(뛰어넘는 잡귀) → 체로 붙잡기
        "name": "14. 체 거는 밤", "seed": 14014, "yard": "shrine",
        "intro": [(20, H, 2), (32, H, 4)],
        "phases": [
            {"start": 50, "n": 12, "gap": 4, "mix": [H, E], "lanes": "random"},
            {"start": 120, "n": 15, "gap": 1.0, "mix": [H], "lanes": [4, 1, 3], "group": 5},
            {"start": 200, "n": 24, "gap": 0.4, "mix": [H, E, W, H], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "혼불 떼가 몰려온다!")],
    },
    "stage_15": {  # 야광귀: 걸개의 부적을 훔침 → 체·장승으로 막기
        "name": "15. 야광귀 오는 밤", "seed": 15015, "yard": "shrine",
        "intro": [(22, E, 2), (38, Y, 1)],
        "phases": [
            {"start": 55, "n": 12, "gap": 4.5, "mix": [Y, E, H], "lanes": "random"},
            {"start": 125, "n": 10, "gap": 1.0, "mix": [Y], "lanes": [0, 4, 2], "group": 5},
            {"start": 200, "n": 24, "gap": 0.45, "mix": [Y, E, D, H], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "야광귀가 몰려온다!")],
    },
    "stage_16": {  # 소금 단지 배우기: 가까이 붙는 무더기 → 소금으로 밀어내기
        "name": "16. 소금 뿌리기", "seed": 16016, "yard": "shrine",
        "intro": [(20, E, 2), (34, W, 1)],
        "phases": [
            {"start": 50, "n": 12, "gap": 4.5, "mix": [E, W, Y], "lanes": "random"},
            # 2026-11-27 무더기 하나(8마리)에 물귀신 2·혼불 2 → 1·1(사람 흉내 봇 "보통"이 여기서 하나뿐인 액막이를 쓰고 마지막 무더기에 짐)
            {"start": 120, "n": 16, "gap": 0.5, "mix": [E, H, E, E, W, E, E, E], "lanes": [1, 3], "group": 8},
            # 2026-11-20 끝 무더기에서 두억시니·물귀신을 뺌(사용자: "16판 손보기 진행해줘"): 체력 많은 잡귀(물귀신 6·두억시니 3)가
            # 끝에 남아 마지막 등장 뒤 76초를 깎기만 했음 → 빠른 잡귀로(꼬리 44초). 물귀신은 앞 두 단계에 그대로 나옴
            # 2026-11-27 뛰어넘는 잡귀를 4마리 중 2 → 1(사용자: "세 가지 모두 진행해줘" — 사람 흉내 봇은 익숙한 사람도 막힘: 뛰어넘는
            # 야광귀·혼불이 12초 안에 다섯 줄 모두로 와서 장승(30초)·체(15초) 다시 놓기로 못 막음 — 9판과 같은 구조).
            # 세 줄로 모으면 줄마다 몰려 더 어려웠음(봇 0/8). 마릿수·때·줄은 그대로
            {"start": 200, "n": 24, "gap": 0.45, "mix": [E, Y, E, E], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(194, "잡귀 무더기가 몰려온다!")],
    },
    "stage_17": {  # 불가사리: 해태 불꽃에 덜 다치고 먹으면 커짐 → 소금 단지로
        "name": "17. 쇠 먹는 불가사리", "seed": 17017, "yard": "shrine",
        "intro": [(22, E, 2), (40, B, 2)],
        "phases": [
            {"start": 60, "n": 10, "gap": 6, "mix": [B, E, H], "lanes": "random"},
            {"start": 130, "n": 6, "gap": 7, "mix": [B], "lanes": [1, 3, 0, 4, 2]},
            # 2026-11-10 끝 무더기에서 불가사리를 뺌(사용자: "지금 손봐줘, 17판 꼬리"): 불가사리는 벽을 먹으며 커지고 회복해서
            # 마지막에 나오면 판이 끝난 뒤에도 100초 넘게 깎기만 했음(꼬리 192초 → 94초). 불가사리는 앞 두 단계에 그대로 나옴
            {"start": 200, "n": 22, "gap": 0.5, "mix": [D, E, Y, E, H, Y], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "잡귀 무더기가 몰려온다!")],
    },
    "stage_18": {  # 섞기 1: 마당 2 잡귀가 흩어져 옴
        "name": "18. 안개 낀 산길", "seed": 18018, "yard": "shrine",
        "intro": [(20, E, 2), (34, Y, 1)],
        "phases": [
            # 2026-11-10 앞·가운데를 채움(사용자: "18판 강도"): 처음 2분이 1~3마리로 한산하고 액막이 없이 별 3개였음.
            # 강도 k를 올리면 끝 무더기가 커져 봇이 못 깸(0.30은 3/8) → k는 그대로 두고 첫 단계 14→24(간격 4.5→3.5), 가운데 무더기 12→16
            {"start": 50, "n": 24, "gap": 3.5, "mix": [D, Y, B, H, E], "lanes": "random"},
            {"start": 125, "n": 16, "gap": 0.5, "mix": [E, W, H], "lanes": [0, 3], "group": 6},
            {"start": 200, "n": 26, "gap": 0.4, "mix": [D, Y, B, E, H], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "산길에 백귀야행이 몰려온다!")],
    },
    "stage_19": {  # 섞기 2: 모두 섞인 무더기
        "name": "19. 서낭당 백귀야행", "seed": 19019, "yard": "shrine",
        "intro": [(20, E, 2), (30, H, 3)],
        "phases": [
            {"start": 45, "n": 14, "gap": 4, "mix": [D, Y, B, W, H], "lanes": "random"},
            {"start": 110, "n": 14, "gap": 0.5, "mix": [W, H, E, Y], "lanes": [1, 3], "group": 6},
            {"start": 205, "n": 30, "gap": 0.35, "mix": [D, Y, B, H, E], "lanes": [0, 1, 2, 3, 4, 2], "group": 3},
        ],
        "big": [(199, "백귀야행이 몰려온다!")],
    },
    "stage_20": {  # 보스: 이무기가 줄을 옮겨 다님 → 여러 줄에 공격수
        # 2026-11-17 손봄(사용자: "20판 보스 손보기 진행해줘"): 전엔 이무기가 오는 130초까지 거의 비어 있어 방어가 다 갖춰졌고
        # (처음 2분 화면 위 잡귀 평균 1.0), 체력 6000 이무기와 마지막 무더기의 두억시니·불가사리를 80초 넘게 깎기만 했으며,
        # 봇이 액막이 없이 담장 3.4칸 밖에서 깼음. → 이무기 115초(앞에 가벼운 잡귀 7마리), 체력 3000(spirits.json),
        # 마지막 무더기는 빠른 잡귀만 30마리로 촘촘히(두억시니·불가사리는 가운데 단계에만), 강도 0.55 → 0.85
        "name": "20. 이무기", "seed": 20020, "yard": "shrine", "hold_until": 115,
        "intro": [(20, E, 2), (35, Y, 1), (115, I, 2)],
        "phases": [
            {"start": 50, "n": 7, "gap": 8, "mix": [E, H, Y], "lanes": "random"},
            {"start": 130, "n": 10, "gap": 4, "mix": [D, Y, B, H], "lanes": "random"},
            {"start": 125, "n": 8, "gap": 0.5, "mix": [E, H], "lanes": [0, 4], "group": 4},
            {"start": 191, "n": 30, "gap": 0.4, "mix": [Y, H, E, H, Y, E], "lanes": [0, 1, 3, 4, 2], "group": 3},
        ],
        "big": [(110, "이무기가 나타났다!"), (185, "마지막 백귀야행!")],
    },
    # 마당 3 "밤의 궁궐"(2026-11-26): 새 잡귀 하나 ↔ 그걸 푸는 새 수호물 하나 — 22 방상시 → 23 구미호, 24 드므 → 25 화마,
    # 26 처용탈 → 27 역신, 28·29 섞기, 30 지하국 대적. 수호물이 열리는 판엔 그 잡귀가 조금 먼저 나와 써 볼 이유를 줌
    "stage_21": {  # 새 마당 익히기: 마당 1·2 잡귀를 섞어 궁궐 앞마당에서
        "name": "21. 궁궐 앞마당", "seed": 21021, "yard": "palace",
        "intro": [(20, E, 2), (34, Y, 1)],
        "phases": [
            {"start": 50, "n": 14, "gap": 4.5, "mix": [E, H, W, D], "lanes": "random"},
            {"start": 120, "n": 14, "gap": 0.6, "mix": [E, Y, H], "lanes": [1, 3], "group": 7},
            {"start": 200, "n": 26, "gap": 0.4, "mix": [E, H, W, Y, B], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(194, "궁궐에 잡귀가 몰려온다!")],
    },
    "stage_22": {  # 방상시 배우기: 구미호가 드문드문 섞여 옴 → 방상시로 드러내기
        "name": "22. 나례의 밤", "seed": 22022, "yard": "palace",
        "intro": [(20, E, 2), (40, K, 2)],
        "phases": [
            {"start": 55, "n": 12, "gap": 5, "mix": [E, K, H], "lanes": "random"},
            {"start": 125, "n": 12, "gap": 0.8, "mix": [E, E, K], "lanes": [1, 3, 2], "group": 4},
            {"start": 200, "n": 24, "gap": 0.45, "mix": [E, K, W, H], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(194, "잡귀 무리가 몰려온다!")],
    },
    "stage_23": {  # 구미호: 둔갑한 무리가 한 줄로 → 방상시 없으면 그 줄이 뚫림
        "name": "23. 구미호의 둔갑", "seed": 23023, "yard": "palace",
        "intro": [(22, E, 2), (38, K, 1)],
        "phases": [
            {"start": 55, "n": 12, "gap": 4.5, "mix": [K, E, H], "lanes": "random"},
            {"start": 125, "n": 10, "gap": 1.0, "mix": [K], "lanes": [1, 3, 0, 4], "group": 3},
            {"start": 200, "n": 24, "gap": 0.45, "mix": [K, E, D, H], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "구미호가 몰려온다!")],
    },
    "stage_24": {  # 드므 배우기: 화마가 하나씩 → 드므로 멈추게
        "name": "24. 드므에 비친 달", "seed": 24024, "yard": "palace",
        "intro": [(20, E, 2), (40, F, 2)],
        "phases": [
            {"start": 55, "n": 12, "gap": 5, "mix": [E, F, H, K], "lanes": "random"},
            {"start": 125, "n": 10, "gap": 1.0, "mix": [E, F], "lanes": [1, 3, 2], "group": 3},
            {"start": 200, "n": 24, "gap": 0.45, "mix": [E, F, W, H, K], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(194, "잡귀 무리가 몰려온다!")],
    },
    "stage_25": {  # 화마: 멀리서 불을 뿜는 무리 → 드므 없으면 벽 뒤 공격수가 탐
        "name": "25. 불귀신 화마", "seed": 25025, "yard": "palace",
        "intro": [(22, E, 2), (38, F, 1)],
        "phases": [
            {"start": 60, "n": 10, "gap": 6, "mix": [F, E, K], "lanes": "random"},
            {"start": 130, "n": 6, "gap": 7, "mix": [F], "lanes": [1, 3, 0, 4, 2]},
            {"start": 200, "n": 22, "gap": 0.5, "mix": [F, E, H, K, E], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "화마가 몰려온다!")],
    },
    "stage_26": {  # 처용탈 배우기: 역신이 드문드문 → 처용탈로 병 막기
        "name": "26. 처용의 얼굴", "seed": 26026, "yard": "palace",
        "intro": [(20, E, 2), (40, P, 2)],
        "phases": [
            {"start": 55, "n": 12, "gap": 5, "mix": [E, P, H, F], "lanes": "random"},
            {"start": 125, "n": 12, "gap": 0.8, "mix": [E, P, E], "lanes": [1, 3, 2], "group": 4},
            {"start": 200, "n": 24, "gap": 0.45, "mix": [E, P, K, H], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(194, "잡귀 무리가 몰려온다!")],
    },
    "stage_27": {  # 역신: 병을 옮기는 무리 → 처용탈 없으면 공격수가 다 느려짐
        "name": "27. 역신의 행렬", "seed": 27027, "yard": "palace",
        "intro": [(22, E, 2), (38, P, 1)],
        "phases": [
            {"start": 60, "n": 10, "gap": 6, "mix": [P, E, F], "lanes": "random"},
            {"start": 130, "n": 8, "gap": 6, "mix": [P], "lanes": [1, 3, 0, 4, 2]},
            {"start": 200, "n": 22, "gap": 0.5, "mix": [P, E, H, K, E], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "역신이 몰려온다!")],
    },
    "stage_28": {  # 섞기 1: 마당 3 잡귀가 흩어져 옴
        "name": "28. 달빛 아래 행각", "seed": 28028, "yard": "palace",
        "intro": [(20, E, 2), (34, K, 1)],
        "phases": [
            # 섞기 판은 마당 3 잡귀 + 달걀귀신·혼불만: 출진 준비 6장(걸개·해태 + 방상시·드므·처용탈 + 혼불을 막는 장승)으로 풀 수 있게.
            # (물귀신을 섞으면 청사초롱이 추천에 끼어 벽이 빠졌고 봇이 0/8 — 2026-11-26)
            # 2026-11-27 사용자: "두 가지 다 진행해줘" — 판마다 꼭 필요한 수호물 재기(tests/bots/required_cards.md) 뒤: 역신을 빼 구미호·화마 판으로(장승·방상시·드므 + 걸개·해태 = 5장, 한 자리는 고르게)
            {"start": 50, "n": 22, "gap": 3.5, "mix": [K, F, H, E], "lanes": "random"},
            {"start": 125, "n": 16, "gap": 0.5, "mix": [E, H, E], "lanes": [0, 3], "group": 6},
            {"start": 200, "n": 26, "gap": 0.4, "mix": [K, F, E, H], "lanes": [0, 2, 4, 1, 3], "group": 2},
        ],
        "big": [(194, "궁궐에 백귀야행이 몰려온다!")],
    },
    "stage_29": {  # 섞기 2: 세 마당 잡귀가 모두 섞인 무더기
        "name": "29. 궁궐 백귀야행", "seed": 29029, "yard": "palace",
        # 2026-11-27 사용자: "두 가지 다 진행해줘" — 판마다 꼭 필요한 수호물 재기(tests/bots/required_cards.md) 뒤: 화마를 빼 구미호·역신 판으로(장승·방상시·처용탈 + 걸개·해태 = 5장)
        "intro": [(20, E, 2), (30, P, 3)],
        "phases": [
            {"start": 45, "n": 14, "gap": 4, "mix": [K, P, H, E], "lanes": "random"},
            {"start": 110, "n": 14, "gap": 0.5, "mix": [H, E, E, K], "lanes": [1, 3], "group": 6},
            {"start": 205, "n": 30, "gap": 0.35, "mix": [K, P, E, H, E], "lanes": [0, 1, 2, 3, 4, 2], "group": 3},
        ],
        "big": [(199, "백귀야행이 몰려온다!")],
    },
    "stage_30": {  # 보스: 지하국 대적이 세 줄을 밟고 옴 → 가운데 줄과 위아래 줄을 함께 지키기
        "name": "30. 지하국 대적", "seed": 30030, "yard": "palace", "hold_until": 115,
        "intro": [(20, E, 2), (35, K, 1), (115, J, 2)],
        "phases": [
            # 추천 6장 = 걸개·해태·방상시(구미호)·장승(혼불)·도깨비(대적)·드므(화마) — 역신은 빼서 처용탈 없이도 풀리게
            {"start": 50, "n": 7, "gap": 8, "mix": [E, H, K], "lanes": "random"},
            {"start": 130, "n": 10, "gap": 4, "mix": [F, K, H, E], "lanes": "random"},
            {"start": 125, "n": 8, "gap": 0.5, "mix": [E, H], "lanes": [0, 4], "group": 4},
            {"start": 191, "n": 30, "gap": 0.4, "mix": [K, H, E, H, K, E], "lanes": [0, 1, 3, 4, 2], "group": 3},
        ],
        "big": [(110, "지하국 대적이 나타났다!"), (185, "마지막 백귀야행!")],
    },
    # ---------------------------------------------------------------- 도전 판(2026-11-26): 그 마당 잡귀를 모두 섞고 우두머리가 끼는 긴 밤
    "challenge_01": {
        "name": "도전. 해질녘 백귀야행", "seed": 101001, "yard": "folk", "challenge": {"stars_required": 20},
        "intro": [(20, E, 2), (30, H, 1), (150, G, 2), (250, G, 1)],
        "phases": [
            {"start": 40, "n": 20, "gap": 4, "mix": [E, H, W, E], "lanes": "random"},
            {"start": 110, "n": 18, "gap": 0.5, "mix": [E, H, E], "lanes": [0, 4, 2], "group": 6},
            {"start": 190, "n": 24, "gap": 2.2, "mix": [W, H, E, W], "lanes": "random"},
            {"start": 260, "n": 36, "gap": 0.35, "mix": [E, H, W, E, H], "lanes": [0, 1, 2, 3, 4], "group": 3},
        ],
        "big": [(145, "그슨대가 나타났다!"), (245, "마지막 백귀야행!")],
    },
    "challenge_02": {
        "name": "도전. 서낭당 큰굿", "seed": 102002, "yard": "shrine", "challenge": {"stars_required": 20},
        # 2026-11-27 엄나무 체력 1500→1000 뒤: 규칙 추천(청사초롱 포함, 장승 없음)은 야광귀가 엄나무를 뛰어넘어 봇 0/8 → 추천을 데이터로
        "recommend": ["talisman_stand", "haetae", "jangseung", "eomnamu", "chae", "salt_jar"],
        # 혼불은 빼고(엄나무·체를 뛰어넘어 벽이 장승뿐 — 2026-11-26 봇 0/8), 서낭당 잡귀와 달걀귀신만
        "intro": [(20, E, 2), (30, D, 1), (200, I, 2)],
        "phases": [
            {"start": 45, "n": 18, "gap": 4, "mix": [D, Y, B, E], "lanes": "random"},
            {"start": 115, "n": 14, "gap": 0.5, "mix": [Y, E, Y], "lanes": [1, 3], "group": 4},
            {"start": 170, "n": 20, "gap": 2.5, "mix": [B, D, Y, E], "lanes": "random"},
            {"start": 240, "n": 30, "gap": 0.4, "mix": [D, Y, B, E, E], "lanes": [0, 2, 4, 1, 3], "group": 3},
        ],
        "big": [(195, "이무기가 깨어났다!"), (234, "마지막 백귀야행!")],
    },
    "challenge_03": {
        "name": "도전. 궁궐의 가장 긴 밤", "seed": 103003, "yard": "palace", "challenge": {"stars_required": 20},
        # 궁궐 잡귀 셋 + 대적, 무더기는 달걀귀신만(숨은 구미호 무더기는 방상시 한 줄로 못 막음 — 2026-11-26 봇 0/8).
        # 추천 6장은 데이터로: 걸개·해태·장승(벽)·방상시·드므·처용탈 — 규칙 추천(도깨비 포함, 벽 없음)은 봇 0/8
        "recommend": ["talisman_stand", "haetae", "jangseung", "bangsangsi", "deumeu", "cheoyong"],
        "intro": [(20, E, 2), (32, K, 1), (180, J, 2)],
        "phases": [
            {"start": 45, "n": 18, "gap": 4, "mix": [K, F, P, E], "lanes": "random"},
            {"start": 115, "n": 16, "gap": 0.5, "mix": [E, E, E], "lanes": [0, 4], "group": 4},
            {"start": 165, "n": 18, "gap": 2.5, "mix": [F, P, K, E], "lanes": "random"},
            {"start": 235, "n": 30, "gap": 0.4, "mix": [E, F, E, P, E, K], "lanes": [0, 1, 2, 3, 4], "group": 3},
        ],
        "big": [(175, "지하국 대적이 다시 나타났다!"), (229, "마지막 백귀야행!")],
    },
}


def _pick(seed: int, phase: int, i: int) -> random.Random:
    """단계·순번마다 따로 고정된 난수. 강도 k로 마릿수가 바뀌어도 i번째 잡귀의 줄·흔들림은 그대로다."""
    return random.Random(f"{seed}-{phase}-{i}")


# 빈 시간 맞추기(2026-11-09 사용자: "7스테이지에서 중간쯤 백귀야행이오기전에 몬스터가 안오는 시간이 긴것같아 이 구간 줄여줘 …
# 전체적인 평균으로 맞혀줘, 8스테이지는 적당하다는 느김 받았어"): 8스테이지 값이 기준.
MAX_GAP = 24.0     # 잡귀와 잡귀 사이 가장 긴 공백(게임 초) — 8스테이지 최대 공백
PRE_WARN = 19.0    # 백귀야행 경고 직전 조용한 시간 상한 — 8스테이지


def pace(events: list, bigs: list, plan: dict, seed: int) -> tuple[list, list]:
    """공백이 MAX_GAP을 넘으면 뒤의 잡귀·경고를 그만큼 앞으로 당긴다(판이 짧아지고 빈 시간이 사라짐).
    보스 판(plan["hold_until"]): 보스가 나오기 전 구간은 당기지 않고(방어를 갖출 시간) 달걀귀신을 드문드문 채운다."""
    events = sorted(events, key=lambda e: e[0])
    bigs = sorted(bigs, key=lambda b: b[0])
    hold = float(plan.get("hold_until", 0.0))
    # 1) 보스 전 빈 구간 채우기
    fill = []
    for (a, _, _), (b, _, _) in zip(events, events[1:]):
        t = a + MAX_GAP
        while a < hold and t < b - 1.0:
            fill.append((round(t, 1), "egg_ghost", _pick(seed, 99, len(fill)).randrange(ROWS)))
            t += MAX_GAP
    events = sorted(events + fill, key=lambda e: e[0])
    # 2) 긴 공백 당기기(보스 전 구간 제외)
    i = 1
    while i < len(events):
        prev = events[i - 1][0]
        gap = events[i][0] - prev
        if gap > MAX_GAP and prev >= hold:
            d = gap - MAX_GAP
            events = events[:i] + [(round(t - d, 1), sp, l) for t, sp, l in events[i:]]
            bigs = [(round(t - d, 1) if t > prev else t, lb) for t, lb in bigs]
        i += 1
    # 3) 경고 직전 조용한 시간
    for bi in range(len(bigs)):
        bt = bigs[bi][0]
        before = [t for t, _, _ in events if t < bt]
        if before and bt - before[-1] > PRE_WARN and before[-1] >= hold:
            d = bt - before[-1] - PRE_WARN
            events = [(round(t - d, 1) if t >= bt else t, sp, l) for t, sp, l in events]
            bigs = [(round(t - d, 1) if t >= bt else t, lb) for t, lb in bigs]
    return events, bigs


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
    bigs = list(plan["big"])
    if not legacy:
        events, bigs = pace(events, bigs, plan, plan["seed"])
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
        "big_waves": [{"time": t, "label": label} for t, label in bigs],
        "spawns": spawns,
        **({"yard": plan["yard"]} if "yard" in plan else {}),
        **({"challenge": plan["challenge"]} if "challenge" in plan else {}),
        **({"recommend": plan["recommend"]} if "recommend" in plan else {}),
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
