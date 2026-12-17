# guides/build.md — 내보내기(빌드) 하는 법 (사람이 할 때 연다)

설정은 `game/export_presets.cfg`에 있다(iOS, Windows). 결과물은 `game/build/`(git에 안 올라감).
두 설정 모두 `data/*.json`을 넣고 `tests/`·`addons/gut/`는 뺀다 — 테스트 `export_includes_data`가 지킨다.
2026-11-08 클라우드에서 실제로 꾸러미를 내보내 data 25개 포함·테스트 0개를 확인했고, 꾸러미만으로 실행해 오류가 없었다.

## Windows (.exe 하나로)
1. Godot 4.7.2 에디터 → 편집기 메뉴 → **내보내기 템플릿 관리** → 다운로드·설치(처음 한 번, 약 1GB)
2. 프로젝트 → **내보내기** → "Windows" 고르고 **프로젝트 내보내기** → `game/build/windows/Aekmagi.exe`
3. exe 하나에 게임이 다 들어 있음(embed_pck). 다른 PC에 그 파일만 복사해 실행 가능
4. 처음엔 1280×720 창으로 뜬다. 전체 화면은 설정 창의 "전체 화면" 또는 F11·Alt+Enter(2026-11-11). 명령줄로도 가능: `GODOT --headless --path game --export-release "Windows"`(템플릿은 `~/.local/share/godot/export_templates/4.7.2.stable/`)

## iOS (TestFlight)
필요: Mac, Xcode, Apple 개발자 계정(연 $99).
1. Mac에서 저장소를 받고 Godot 4.7.2로 `game/project.godot` 열기 → 내보내기 템플릿 설치(위와 같음)
2. 프로젝트 → 내보내기 → "iOS":
   - **App Store Team ID**: `WZPKC75Y6Q`(2026-12-10, 이미 설정에 들어 있음)
   - **Bundle Identifier**: `com.jinseong.aekmagi`(2026-12-10 Apple Developer에 등록, App Store Connect 앱 "액막이: 요괴 마당 지키기"와 같음 — 이미 설정에 들어 있음)
   - **Short Version** `1.0.0` / **Version**(빌드 번호) `1` — TestFlight에 올릴 때마다 빌드 번호를 1씩 올린다
   - 화면 방향: 가로(왼쪽·오른쪽)만 켜져 있음
3. **프로젝트 내보내기** → Xcode 프로젝트가 생김 → Xcode에서 열어 서명(Signing) 확인 → Product ▸ Archive → TestFlight로 업로드
4. 처음 실행 때 확인: 튜토리얼이 나오고 1스테이지가 시작되면 데이터는 정상(데이터가 빠지면 화면이 비거나 카드가 없음)

## 아이콘·이름
- 앱 이름: 지금 "Aekmagi"(project.godot), Windows 제품명 "액막이". 바꾸려면 project.godot `config/name`
- 아이콘: game/icon.png(2026-11-08 A안 해태 얼굴, 원본 art_raw/icon/icon.png → `python3 tools/import_art.py icon`). project.godot의 config/icon으로 지정 — Windows exe·iOS 앱 모두 이 그림을 씀. 내보낸 뒤 실제 exe·홈 화면 아이콘이 바뀌었는지 눈으로 확인

## 체험판 / 전체판 (2026-12-08)
- 모바일(iOS·Android) 빌드는 체험판: 해질녘 마당(1~10판)·해질녘 도전만 무료, 나머지는 앱 안 구매 "전체 열기"(`data/store.json` product_id). PC 빌드는 전체판.
- 내보내기 설정의 사용자 지정 기능(custom features)으로 바꿀 수 있음: 모바일에 `full`을 넣으면 전체판(지인 테스트용), PC에 `trial`을 넣으면 체험판(구매 흐름 확인용).
- PC에선 가짜 결제(바로 성공). iOS 빌드에 StoreKit 플러그인(아래)이 들어 있으면 진짜 결제(디버그 빌드는 샌드박스). 플러그인 없이 내보낸 iOS 릴리스는 "지금은 결제를 할 수 없어요".

## iOS 결제(StoreKit 2) 붙이기 (2026-12-09)
게임 코드는 준비됨(autoload/store.gd StoreKitProvider). 플러그인 바이너리는 Mac에서 한 번 빌드해 넣어야 한다.
플러그인: github.com/godot-sdk-integrations/godot-storekit2 (MIT). 미리 빌드된 파일은 Godot 4.6.2까지라 4.7.2용은 직접 빌드.

### 1) 플러그인 빌드 (Mac 터미널, 처음 한 번·Godot 버전을 바꿀 때마다)
```
pip3 install scons
git clone --recursive https://github.com/godot-sdk-integrations/godot-storekit2
cd godot-storekit2/godot && git fetch --tags && git switch -d 4.7.2-stable && cd ..
./scripts/generate_headers.sh      # 엔진 헤더 만들기(몇 분, 마지막에 멈춘 듯해도 timeout으로 끝남)
./scripts/make_release.sh          # → bin/godot-storekit2/ (gdip + debug/release xcframework)
```
2. `bin/godot-storekit2` 폴더를 통째로 `game/ios/plugins/`에 복사 → `game/ios/plugins/godot-storekit2/godot-storekit2.gdip`가 있어야 함(폴더 안 `.gdignore` 그대로). 이 폴더는 git에 올려도 됨.
3. Godot 프로젝트 → 내보내기 → iOS → 플러그인 칸에 "godot-storekit2"가 보이고 켜져 있는지(설정 파일에 이미 켜 둠).

### 2) App Store Connect
1. 계약·세금·은행(유료 앱 계약)이 "활성"이어야 앱 안 구매가 됨.
2. 앱 → 앱 내 구입 → **비소모성** 추가: 제품 ID `aekmagi.full_unlock`(data/store.json product_id와 같게), 가격 3,300원, 표시 이름·설명(한·영), 심사용 스크린샷(구매 창).
3. 사용자 및 액세스 → 샌드박스 → 테스터 추가(실제 애플 계정과 다른 이메일).

### 3) 아이폰에서 확인 (사람)
- 체험판 빌드(기능 태그 full 없이)로 TestFlight 또는 Xcode 실행 → 마당 2 탭 → 구매 창에 스토어 가격(₩3,300)이 보이는지
- "전체 열기" → 애플 결제 창(샌드박스) → 사면 바로 다음 마당이 열리는지
- 앱 지웠다 다시 깔기 → 켜면 저절로 전체판인지(로그인 창 없이)
- 설정 창 "구매 복원" → 애플 로그인 → 전체판, 산 적 없는 계정은 "복원할 구매가 없어요"
- 결제 창에서 취소 → "구매를 마치지 않았어요"
- 화면에 가격이 "3,300원"(대체 글)으로 나오면 상품 정보를 못 받은 것: 제품 ID·계약·번들 ID 확인

## 스토어 자료 (2026-12-09)
- 글(이름·부제·설명·키워드·앱 안 구입·연령 등급·개인정보·심사 메모, 한·영): `store/listing.md` — App Store Connect에 그대로 붙여 넣기
- 개인정보 처리방침·지원 페이지: `docs/privacy/index.html`, `docs/index.html` → GitHub Pages(main, /docs)로 공개. `<연락 이메일>`을 채울 것
- iOS Info.plist: 암호화 면제(`ITSAppUsesNonExemptEncryption = NO`)는 Godot가 기본으로 넣음(설정에 또 넣으면 키가 두 번 — 넣지 말 것), 지원 언어(ko·en)는 설정의 추가 plist에. 한국어 기기 홈 화면 이름은 "액막이"(project.godot `config/name_localized` + 빈 번역 `assets/i18n/app_name_ko.po`(.tres는 켤 때마다 로더 오류 — .po로) — 프로젝트 번역 목록에 있는 언어만 ko.lproj가 생김), 그 밖엔 "Aekmagi"

### 스토어 스크린샷 만들기
봇이 실제로 두는 판을 정해진 시각까지 돌려 찍는다(같은 시드 → 같은 장면). 저장소 루트에서, 크기·언어마다 한 번(한 번에 1~2분):
```
AEKMAGI_LANG=ko xvfb-run -a -s "-screen 0 2868x1320x24" GODOT --path game --resolution 2868x1320 -s res://tests/screens/store_shots.gd -- <폴더>/iphone_ko
AEKMAGI_LANG=ko xvfb-run -a -s "-screen 0 2752x2064x24" GODOT --path game --resolution 2752x2064 -s res://tests/screens/store_shots.gd -- <폴더>/ipad_ko
```
(영어는 `AEKMAGI_LANG=en`, 폴더 `_en`.) iPhone 6.9″ = 2868×1320, iPad 13″ = 2752×2064(가로). 7장: 판 셋 · 마당 고르기 · 도감 · 출진 준비 + 심사용 구매 창. PNG가 커서 저장소엔 안 넣고, 올릴 땐 JPEG로 바꿔도 됨.

## TestFlight 전체판 (2026-12-10 — 사업자 없이 먼저 게임 자체를 시험)
사용자: "그럼 TestFlight 전체판으로 먼저 진행하자" (사업자등록 전이라 결제는 못 씀 → 잠금 없는 전체판으로 테스트)
- 내보내기 설정 **"iOS TestFlight 전체판"**: 기능 태그 `full`(30판 모두 열림, 구매 창·잠금 없음), 결제 플러그인 꺼짐(플러그인 빌드 필요 없음), "Export Project Only"(Xcode 프로젝트만 만듦 — .ipa는 Xcode에서)
- 2026-12-10 클라우드(Linux)에서 실제로 Xcode 프로젝트를 내보내 확인: 번들 ID·iOS 15·데이터 52개·테스트 빠짐·`full` 태그·ko/en 홈 화면 이름·암호화 면제 키 1개

### 명령 한 줄로 올리기 (2026-12-17 — 사용자: "명령어로 올릴수있게 스크립트 짜줘")
처음 한 번: Xcode(16 이상) 설치·실행(약관 동의) → Xcode ▸ Settings ▸ Accounts에 애플 계정 로그인 → Godot 4.7.2(macOS)를 /Applications에(~/Downloads도 찾음) → **아이폰을 케이블로 Mac에 한 번 연결**(신뢰·개발자 모드 켜기, Xcode ▸ Window ▸ Devices and Simulators에 보이게 — 자동 서명은 팀에 기기가 0대면 "no devices"로 아카이브 실패). 그다음은 저장소 루트에서:
```bash
tools/ios_testflight.sh
```
- 하는 일: iOS 내보내기 템플릿 없으면 받기(약 1.2GB, 한 번) → Godot로 "iOS TestFlight 전체판" Xcode 프로젝트 → `xcodebuild archive`(자동 서명, 팀 WZPKC75Y6Q) → App Store Connect 업로드
- 빌드 번호는 지금 시각(예 `261217.1530`)이라 올릴 때마다 저절로 커짐. 직접 정하려면 `--build 7`
- `--no-upload`: 올리지 않고 `.ipa`만(`game/build/ios_full/ipa/`), `--preset "iOS"`: 다른 설정(결제판은 플러그인 빌드 뒤에)
- Godot가 다른 곳에 있으면 `GODOT=/경로/Godot tools/ios_testflight.sh`
- Xcode 로그인 대신 App Store Connect API 키(.p8): `ASC_KEY_ID=… ASC_ISSUER_ID=… ASC_KEY_PATH=… tools/ios_testflight.sh`
- 실패하면 로그 파일 위치를 알려 줌: `game/build/ios_full/godot_export.log`, `xcode_archive.log`, `xcode_export.log`
- Release 서명을 "Apple Development"로 둠(설정 `code_sign_identity_release`): Godot 기본 "Apple Distribution" + 자동 서명은 Xcode 아카이브에서 "conflicting provisioning settings"가 남. 배포 서명은 업로드 단계에서 Xcode가 바꿔 줌
- 다른 프로젝트에서 Mac으로 실제 돌린 스크립트(사용자 제공, 2026-12-17)에서 가져온 것: Godot 격리 표시(xattr) 지우기, Xcode 처음 설정·xcode-select 확인, ETC2/ASTC 설정 확인, 명령줄에서도 서명 "Apple Development" 덮어쓰기, "no devices" 안내
- 2026-12-17 클라우드(Linux)에서 가짜 xcodebuild로 순서·인자·실패 메시지를 확인. 실제 서명·업로드는 Mac에서 처음 돌릴 때 확인

### Mac에서 순서 (Xcode 화면으로 할 때)
1. Xcode 설치(App Store) → 한 번 실행해 추가 구성요소 설치
2. Godot 4.7.2(macOS) 설치 → 저장소 받기 → `game/project.godot` 열기 → 편집기 ▸ 내보내기 템플릿 관리 ▸ 다운로드
3. 프로젝트 ▸ 내보내기 ▸ **iOS TestFlight 전체판** ▸ 프로젝트 내보내기(팀 ID WZPKC75Y6Q·번들 ID는 이미 들어 있음) → `game/build/ios_full/Aekmagi.xcodeproj`
4. Xcode로 `Aekmagi.xcodeproj` 열기 → 왼쪽 Aekmagi 프로젝트 ▸ Signing & Capabilities ▸ Automatically manage signing 켜기, Team 고르기
5. (권장) 아이폰을 케이블로 연결, 아이폰 설정 ▸ 개인정보 보호 및 보안 ▸ 개발자 모드 켜기 → Xcode ▶로 실행해 켜지는지 확인
6. 위쪽 기기 칸 **Any iOS Device (arm64)** → Product ▸ Archive → Organizer ▸ Distribute App ▸ App Store Connect ▸ Upload
7. 10~30분 뒤 App Store Connect ▸ 앱 ▸ TestFlight ▸ 내부 테스트 그룹에 본인 추가 → 아이폰 TestFlight 앱으로 설치
8. 다시 올릴 땐 설정의 Version(빌드 번호)을 1씩 올림(2, 3, …) — 스크립트는 시각으로 알아서 올림
