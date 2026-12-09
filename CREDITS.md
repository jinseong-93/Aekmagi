# CREDITS — 외부 리소스·라이선스 기록

| 리소스 | 출처 | 라이선스 / 조건 | 사용처 |
|---|---|---|---|
| (예) 효과음 팩 | Kenney 등 | CC0 (출처 표기 의무 없음, 표기 권장) | 효과음 |
| Noto Sans KR (가변, 한글·영문만 남긴 부분집합) | google/fonts (Adobe·Google) | SIL OFL 1.1 — 상업 이용 가능, 글꼴 단독 판매 금지. 원문 `game/assets/ui/fonts/NotoSansKR-OFL.txt` | UI 전체 글꼴 (그레이박스용, 최종 글꼴은 M3/M4에 결정) |
| 송명 Song Myung (game/assets/ui/fonts/SongMyung-Regular.ttf) | google/fonts (The SongMyung Project Authors) | SIL OFL 1.1 — 상업 이용 가능, 글꼴 단독 판매 금지. 원문 `game/assets/ui/fonts/SongMyung-OFL.txt` | 제목·결과·배너·버튼 등 큰 글자(2026-11-10) |
| 효과음 28종 (game/assets/sfx/*.wav) | 자체 제작 — tools/make_sfx.py로 숫자 합성(징·북·방울·나무 느낌) | 외부 리소스 없음(자유롭게 사용) | 모든 효과음. 녹음 소리로 바꿀 땐 같은 이름 파일로 교체하고 여기 기록 |
| 배경음 7곡 (game/assets/music/*.ogg: yard·yard_tense·shrine·shrine_tense·palace·palace_tense·boss) | 자체 제작 — tools/make_bgm.py로 숫자 합성(가야금·대금 가락, 장구, 징, 무당 방울, 편종, 5음) | 외부 리소스 없음(자유롭게 사용) | 마당별 평소·긴장 곡 + 우두머리 곡(2026-11-26). 바꿀 땐 같은 이름 .ogg로 교체하고 여기 기록 |
| Godot StoreKit 2 (iOS 결제 플러그인) | github.com/godot-sdk-integrations/godot-storekit2 (Vertex Ludi) | MIT — 원문을 끝맺음 "사용한 소프트웨어"(layout.json ending.notices)에 넣음 | iOS 앱 안 구매 "전체 열기"(2026-12-09). 바이너리는 Mac에서 빌드해 game/ios/plugins/에(guides/build.md) |
| GUT 9.7.1 | github.com/bitwes/Gut | MIT (`game/addons/gut/LICENSE.md`) | 테스트 프레임워크 (게임 빌드에는 불필요) |

- 캐릭터·배경 그림: Gemini로 생성. 상업 이용 조건을 출시 전에 구글 약관에서 확인하고 여기 적는다.
- 배경 제거 등 도구(rembg 등)는 라이선스를 확인하고 여기 적는다.
- 폰트: 상업 이용 가능한 한글 폰트만(라이선스 문서 함께 보관).
