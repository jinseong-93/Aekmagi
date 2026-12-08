# guides/testing.md — 테스트·봇·성능 (테스트 작업 시에만 연다)

## 실행 명령
테스트 프레임워크: **GUT 9.7.1** (`game/addons/gut`, 순수 GDScript, 종료 코드 0=통과 1=실패).
Godot: **4.7.2-stable**. 아래 `GODOT`는 실행 파일 전체 경로로 바꾼다.
- 클라우드 세션(Linux): `/opt/godot/Godot_v4.7.2-stable_linux.x86_64` — 세션마다 새로 받아야 함(컨테이너가 지워짐)
- macOS: `/Applications/Godot.app/Contents/MacOS/Godot`

모든 명령은 저장소 루트에서 실행한다.
- 처음 한 번(또는 새 class_name 추가 후): `GODOT --headless --path game --import`
  — 클래스 목록(.godot/)이 없으면 GUT가 `GutTest`·`DataLoader` 등을 못 찾는다.
- P0: `GODOT --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/p0 -ginclude_subdirs -gexit`
- P1: `GODOT --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/p1 -ginclude_subdirs -gexit`
- P0+P1 한 번에: `GODOT --headless --path game -s addons/gut/gut_cmdln.gd -gexit` (`game/.gutconfig.json`의 dirs 사용)
- 봇: `GODOT --headless --path game -s addons/gut/gut_cmdln.gd -gdir=res://tests/bots -gexit`
  — 봇 로직은 `tests/bots/stage_bot.gd`(place·collect_drop만 사용), 결과는 `tests/bots/results.csv`에 누적.
- 흐름 점검: `GODOT --headless --path game -s res://tests/flow/flow_walk.gd` (종료 코드 0 = 문제 없음, 약 1분)
- 영어로 한 번 더(글·UI를 고쳤으면): 앞에 `AEKMAGI_LANG=en`을 붙여 P0+P1·흐름 점검을 돌린다 — 테스트는 한국어 글 대신 `Lang.t("…")`로 비교하므로 두 언어 모두 통과해야 한다. 새 테스트에서 화면 글을 비교할 때도 `Lang.t`를 쓴다.
- 주요 화면 17장(두 언어): `AEKMAGI_LANG=en xvfb-run -a GODOT --path game --resolution 1920x1080 -s res://tests/screens/capture_screens.gd -- <저장폴더>` (`AEKMAGI_LANG`을 빼면 한국어, 진짜 저장은 안 건드림)
  — 첫 화면부터 실제 장면을 넘기며 20판까지 이어 가고(이기고 → 다음 마당), 지고 다시 하기·멈춤 메뉴·출진 준비·저장 다시 읽기·도감까지. 봇·GUT가 안 타는 "화면 사이" 버그를 잡는다. scenes/·autoload/를 고치면 돌린다.
  — 화면도 보려면: `xvfb-run -a GODOT --path game --resolution 1920x1080 -s res://tests/flow/flow_walk.gd -- <저장폴더>`
- 화면 확인(스크린샷): `xvfb-run -a GODOT --path game --resolution 1920x1080 -s res://tests/screens/capture_battle.gd -- <저장폴더> [stage_XX]`
  — 봇이 스테이지를 플레이하며 정해진 게임 시각과 결과 화면을 PNG로 저장. 끝에 `lose`를 붙이면 아무것도 안 해서 패배 화면을 찍는다.
- 밸런스 비교(테스트 아님): `GODOT --headless --path game -s res://tests/bots/tune_report.gd [-- stage_03]` — 스테이지마다 가장 최근에 열린 수호물을 쓸 때/안 쓸 때 승패·비상 부적·최근접 거리·남은 부적.
- 스테이지 만들기·강도 자동 조정: `python3 tools/stage_gen.py --all` / `GODOT=… python3 tools/tune_stages.py stage_04 --ks 0.8 1.0 1.2` (봇 비교로 목표를 만족하는 가장 센 강도를 찾아 파일에 남김. 스테이지당 몇 분).
- 플레이 기록 정리(플레이테스트): `python3 tools/play_log_report.py 기록.jsonl [...] [--by-player]` — 게임 설정 창 "플레이 기록 → 복사"로 받은 글을 파일로 저장해서. 판별 도전·첫 승까지·진 원인·액막이·빨리 감기 표(마크다운).
- 효과음 다시 만들기: `python3 tools/make_sfx.py [이름…]` → game/assets/sfx/*.wav (만들 때 클리핑·끝 잡음·무음 수치 검사).
- 그림 가져오기 도구(파이썬): `python3 -m unittest discover -s tools/tests -v` — tools/ 가 바뀌면 실행.
- 첫 화면만: `xvfb-run -a GODOT --path game --write-movie <폴더>/menu.png --fixed-fps 30 --quit-after 20`

주의(headless 입력 테스트): headless는 창 크기가 0이라 화면 늘이기 변환이 1이 아니다. 입력 이벤트를 넣을 때는
`get_viewport().get_final_transform() * 화면좌표`로 창 좌표로 바꿔 넣는다(tests/p1/test_battle_input.gd 참고).
주의(시그널 람다): 테스트에서 `sim.<시그널>.connect(func(): ... sim ...)`처럼 람다가 sim을 붙잡으면 서로 참조해 메모리가 샌다. 시그널 인자만 쓴다.

테스트 파일 규칙: `tests/<단계>/test_<QA이름>.gd`, `extends GutTest`, 함수 이름은 `test_<QA이름>`.

## 단계
| 단계 | 내용 | 언제 |
|---|---|---|
| P0 | 깨지면 게임이 안 되는 것 (데이터 스키마, 배치·비용, 명중, 잡귀 공격, 비상 부적·패배) | 매 작업 |
| P1 | 게임 전반 (감속 중첩, 보스 분열, UI 넘침, 팔레트) | core/abilities/data 변경 시 |
| 봇 | 스테이지 클리어 가능 여부 | 전투·웨이브 데이터 변경 시 |

## 테스트 봇 규칙
- 봇은 **플레이어가 쓰는 조작만** 쓴다: 카드 선택, 칸에 배치, 코인 탭, 삽. — 이유: "봇이 깼다"가 "플레이어도 깰 수 있다"는 뜻이 되도록.
- 시드 고정, 화면 없이(headless) 배속으로 실행.
- 기록: 스테이지, 클리어 여부, 걸린 시간(게임 내 초), 사용한 비상 부적 수, 남은 부적. `tests/bots/results.csv`에 날짜와 함께 누적.
- 봇이 깼다고 사람에게 쉽다는 뜻은 아니다. 난이도는 사람이 플레이해서 정한다.

## 성능 측정
- 측정용 판: 시드 고정, 잡귀 60마리 + 투사체 200개를 유지.
- 목표: 실기기(아이폰)에서 평균 60FPS, 1% 저점 기록. 같은 조건·날짜와 함께 `tests/perf.md`에 기록.
- 느리면 바로 고치지 말고 함수별 시간을 재서 병목부터 찾는다. 고친 뒤에는 결과가 같은지 회귀 테스트.
