# AGENTS.md — 한국 요괴 레인 디펜스(가칭) 작업 규칙

## 0. 최우선 규칙
1. **최신 사용자 지시가 이 파일보다 우선한다.** — 이유: 규칙과 충돌해도 방금 한 말이 사용자의 현재 의도다.
2. **사용자가 직접 고친 파일은 덮어쓰지 않는다.** 확신이 없으면 git log로 작성자를 확인하고, 고쳐야 하면 먼저 묻는다. — 이유: 손으로 다듬은 그림·설정이 AI 버전으로 되돌아가는 일을 막는다.
3. **자동 검사 통과는 재미나 미술 승인이 아니다.** 보고는 항상 ① 코드/테스트로 확인한 것 ② 실행해서 화면으로 본 것 ③ 확인하지 못한 것 세 가지로 나눈다. — 이유: 테스트만 보고 "완료"라고 하면 실제 화면 문제를 놓친다.
4. **한 번에 딱 하나만 제대로 만든다.** — 이유: 여러 작업을 얕게 건드리면 아무것도 완성되지 않는다.
5. **품질 기준: "이걸 다른 사람이 봤을 때도 퀄리티가 떨어지지 않는가?"** 걸리면 커밋하지 않는다.
6. 정보 없이 추측으로 코딩하지 않는다. 모르면 관련 파일을 읽거나 묻는다.
7. 무조건 동의하지 않는다. 지시가 DESIGN.md나 핵심 재미와 충돌하면 그 점을 말한다.

## 1. 작업 시작 시 읽을 파일 (순서대로)
1. DESIGN.md — 전체
2. STATUS.md — "현재 작업", "대기열" 섹션만
3. INBOX.md — [완료] 표시가 없는 항목만

## 2. 한 작업의 순서
1. **읽기**: 위 파일을 읽는다.
2. **고르기**: INBOX의 미완료 지시가 먼저. 없으면 STATUS 대기열에서 하나. INBOX 지시는 STATUS "현재 작업"에 세부 단계로 풀어 쓰고 `← 지금 여기` 표시를 남긴다.
3. **만들기**: 고른 것 하나만. 관련 세부 문서는 이때만 연다(아래 4장).
4. **검사**:
   a. 관련 테스트를 돌린다(5장 기준). 통과하면 화면 확인 전에 먼저 커밋한다. — 이유: 도중에 멈추면 커밋되지 않은 작업이 사라진다.
   b. 게임을 실행해 스크린샷을 찍고 직접 본다. 이상하면 고치고 다시 커밋한다. — 이유: 코드가 돌아가는 것과 실제로 보이는 것은 다르다.
5. **기록**: STATUS.md를 갱신한다. 끝난 항목은 지우지 말고 [완료]와 이유를 붙인다. INBOX 항목에도 [완료]를 붙인다.

## 3. 코드 규칙

### 폴더 구조
```
<프로젝트 루트>/
├─ AGENTS.md, CLAUDE.md, DESIGN.md, INBOX.md, STATUS.md, IDEAS.md, CREDITS.md
├─ guides/              # art.md, juice-review.md, testing.md
├─ mockups/             # 테마 목업, gemini_prompts.md
├─ art_raw/             # Gemini 원본 (사람이 고른 것만). AI는 여기 파일을 수정·삭제하지 않는다
├─ tools/               # import_art.py: 배경 제거·여백 자르기·크기 맞춤 → game/assets
└─ game/                # Godot 프로젝트 루트
   ├─ project.godot
   ├─ data/             # guardians.json, spirits.json, stages/stage_01.json …
   ├─ core/             # 시뮬레이션: grid, lane, economy, wave_runner, combat
   ├─ abilities/        # shoot, slow, smash, produce, block …
   ├─ scenes/           # main_menu, stage_select, battle, result
   ├─ view/             # 캐릭터 표시·코드 애니메이션·이펙트·HUD (시그널만 받음)
   ├─ autoload/         # DataDB, GameState, SaveManager, Audio
   ├─ assets/           # chars/, bg/, ui/, fx/, sfx/
   └─ tests/            # p0/, p1/, bots/
```

- 모든 수치(비용, 체력, 속도, 웨이브)는 `game/data/*.json`에만 둔다. 코드에 매직 넘버를 쓰지 않는다. — 이유: 밸런스를 AI·사람 모두 한 곳에서 고치고 diff로 추적한다.
- `game/core/`는 노드·화면을 참조하지 않는다. 고정 틱(30Hz)으로 계산하고 시그널만 낸다. 난수는 시드 고정 RNG만 쓴다. — 이유: 화면 없이 테스트·봇을 돌리고, 같은 판을 재현하기 위해.
- `game/view/`는 시그널을 받아 그리기만 한다. 판정 로직을 넣지 않는다. — 이유: 연출을 바꿔도 게임 결과가 바뀌면 안 된다.
- 유닛·적은 "데이터 + 능력 조각(`game/abilities/`)" 조합으로 만든다. 새 유닛마다 새 클래스를 만들지 않는다. — 이유: 새 유닛을 코드 대신 데이터로 늘리기 위해.
- 같은 기능을 새로 만들기 전에 기존 코드에서 찾는다.
- 새로 정한 결정은 STATUS.md "최근 결정과 이유"에 날짜와 사용자 말 그대로 적는다. 오래 갈 규칙만 이 파일에 한두 줄로 올린다.

## 4. 세부 문서 (해당 작업일 때만 연다)
- 캐릭터·배경·UI 그림, 그림 가져오기: guides/art.md
- 연출·타격감·UI 반응: guides/juice-review.md
- 테스트·봇·성능 측정: guides/testing.md
- 내보내기(Windows exe·iOS TestFlight): guides/build.md
- 범위 밖 아이디어가 떠오르면 구현하지 말고 IDEAS.md에 한 줄 적는다.

## 5. 테스트 실행 기준
- 그림·문서만 바뀜 → P0만.
- core/, abilities/, data/ 가 바뀜 → P0 + P1 + 관련 스테이지 봇.
- 전체(모든 봇 포함)는 사용자가 요청할 때, 또는 마일스톤 종료 시.
- 같은 실수를 고쳤다면 그 실수를 잡는 테스트를 하나 추가한다. — 이유: 같은 문제를 두 번 겪지 않기 위해.

## 6. 아트 규칙
- 그림 방식 고정: 카툰 일러스트 + 민화 느낌(guides/art.md). 픽셀 아트를 섞지 않는다. — 이유: 섞이면 캐릭터가 따로 논다.
- 그림은 사람이 Gemini로 뽑아 `art_raw/`에 넣는다. AI는 이미지를 직접 그리지 않고, `tools/import_art.py`로 정리해서 `game/assets/`에 넣는다. — 이유: 그림체 일관성은 기준 그림 + 사람의 선택으로 지킨다.
- 그림이 아직 없는 캐릭터는 같은 크기의 색 네모 + 이름 글자로 표시한다. 그림은 파일 교체만으로 바뀌어야 한다. — 이유: 그림 작업이 개발을 막지 않게.
- 움직임은 코드 애니메이션(Tween)으로: 숨쉬기, 공격 기울기, 피격 번쩍임, 잡귀 소멸(셰이더). 부위 분리는 사람이 지시한 캐릭터만.
- 이펙트는 Godot 파티클 + 셰이더로 직접 만든다. 사용한 외부 리소스는 CREDITS.md에 기록한다.

## 7. QA 목록 (이름이 목차다 — 바꾼 것과 이름이 겹치는 것부터)
- data_schema_valid: 모든 data/*.json이 스키마를 통과한다.
- place_guardian_costs_talisman: 배치하면 비용만큼 부적이 줄고, 부족하면 배치되지 않는다.
- projectile_hits_same_lane_only: 투사체는 자기 줄의 잡귀만 맞힌다.
- spirit_attacks_guardian: 잡귀는 수호물 앞에서 멈추고 초당 피해를 준다.
- lane_breach_loses: 잡귀가 담장에 닿으면 바로 패배한다(자동 비상 부적 없음).
- amakki_sweeps_lane: 액막이는 고른 줄의 잡귀에게만 큰 피해를 주고, 판마다 정해진 횟수만 쓸 수 있다.
- art_size_valid: game/assets/chars의 모든 PNG가 투명 배경이고 정해진 크기 범위 안이다.
- ui_text_no_overflow: UI 글자가 칸을 넘치지 않는다.
- bot_stage_XX_clearable: 플레이어 조작만 쓰는 봇이 스테이지를 깰 수 있다.
- sim_deterministic: 같은 시드 + 같은 조작이면 같은 판이 나온다. 아무것도 안 하면 1스테이지는 진다.
- battle_input_places_guardian: 실제 탭 입력으로 카드 선택 → 칸 배치, 부적 탭 → 줍기가 된다.
- remove_guardian_no_refund: 거두면 칸이 비고 환불은 없으며, 막혀 있던 잡귀는 다시 걷는다.
- ui_no_orphans: UI 조각을 만들 때 트리에 안 붙은 떠도는 노드가 없다.
- slow_no_stack: 청사초롱 투사체는 감속을 걸고, 감속은 중첩되지 않으며 시간이 지나면 풀린다.
- puddle_slows_attack: 물귀신은 지나간 칸에 웅덩이를 남기고, 그 칸 수호물은 공격이 느려진다.
- smash_hits_area_once: 도깨비는 준비 시간 뒤 주변 3×3의 잡귀만 한 번 강타하고 떠난다(repeat_sec=0일 때).
- boss_grows_and_splits: 그슨대는 시간 따라 크기·최대 체력·공격이 커지고(상한), 체력 절반 이하(한 방 피해여도)에서 작은 그림자 4개로 갈라진다.
- sfx_valid: 코드·데이터가 부르는 효과음 이름은 모두 data/audio.json과 파일로 있고, 자주 나는 소리는 최소 간격을 지킨다.
- tutorial_guides_first_play: 1스테이지 첫 판엔 안내가 나오고 행동(배치·줍기)으로 넘어가며, 끝내거나 건너뛰면 다시 안 나온다. 안내는 칸 탭을 막지 않는다.
- pause_menu_stops_and_resumes: ≡ 버튼·Esc로 메뉴가 열리면 판이 멈추고 계속하기로 이어지며, 메뉴에서 나가거나 판 화면이 사라지면 멈춤이 풀린다.
- unit_motion_returns_to_rest: 공격·피격·물기 몸짓은 끝나면 몸이 제자리로 돌아오고, 연달아 맞아도 어긋난 채로 남지 않는다.
- units_do_not_overlap: 잡귀가 수호물 앞에서 물 때 그림이 크게 겹치지 않고 허공을 물지도 않으며, 커지는 잡귀는 줄 높이 제한을 넘지 않는다.
- settings_persist_and_apply: 효과음·진동 설정이 저장되고, 효과음 끄기는 음소거·진동 끄기는 진동을 막으며, 설정 창은 멈춘 동안에도 눌린다.
- export_includes_data: 내보내기 설정(iOS·Windows)마다 data/*.json을 넣고 테스트·테스트 도구는 뺀다.
- app_icon_valid: 프로젝트 아이콘이 정해져 있고 1024×1024 정사각형·불투명이다.
- scene_fade_blocks_and_completes: 화면 전환은 막이 덮인 뒤 장면을 한 번만 바꾸고, 전환 중엔 탭을 막으며, 멈춤·슬로모션 중에도 끝난다. 장면 바꾸기는 모두 SceneFader를 거친다.
- lane_warning_shows_danger: 막히지 않은 잡귀가 담장 가까이 오면 그 줄만 붉게 경고하고(가까울수록 진하게), 막힌 잡귀·끝난 판엔 안 하며, 액막이가 남았으면 액막이 버튼도 붉게 맥박친다.
- music_loops_and_persists: 시작하면 기본 배경음이 반복 재생되고, 같은 곡을 다시 불러도 처음부터 다시 하지 않으며, 효과음보다 작고, 배경음 끄기는 음악 채널만 음소거한다.
- stars_earned_and_saved: 별 3개(지키기·액막이 없이·담장 2칸 밖에서)는 sim 값만으로 판정되고, 받은 별은 판끼리 합쳐 저장되며, 결과 화면과 마당 고르기에 보인다.
- fast_forward_doubles_speed: ▶▶ 버튼으로 빨리 감기를 켜면 판 시간이 data배로 흐르고 다시 누르면 원래대로, 켠 상태는 다음 판에도 이어진다.
- (추가되는 대로 여기에)
