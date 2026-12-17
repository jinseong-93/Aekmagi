#!/usr/bin/env bash
# 액막이 iOS 빌드를 명령 한 줄로 TestFlight에 올린다 (macOS 전용).
#
#   tools/ios_testflight.sh              # 내보내기 → 아카이브 → App Store Connect 업로드
#   tools/ios_testflight.sh --no-upload  # 올리지 않고 .ipa만 만들어 본다
#   tools/ios_testflight.sh --build 7    # 빌드 번호를 직접 정한다(기본: 지금 시각 yymmdd.HHMM)
#   tools/ios_testflight.sh --preset "iOS"  # 다른 내보내기 설정(기본: TestFlight 전체판)
#
# 로그인: Xcode ▸ Settings ▸ Accounts 에 애플 계정이 있으면 그것을 쓴다.
#   또는 App Store Connect API 키를 환경 변수로 주면 그것을 쓴다:
#   ASC_KEY_ID=… ASC_ISSUER_ID=… ASC_KEY_PATH=~/keys/AuthKey_….p8 tools/ios_testflight.sh
#
# 필요한 것: Xcode 16 이상, Godot 4.7.2(기본 위치 /Applications/Godot.app, 다르면 GODOT=경로).
# iOS 내보내기 템플릿이 없으면 받아서 깐다(약 1.2GB 내려받기, 한 번만).
set -euo pipefail

GODOT_VERSION="4.7.2"
PRESET="iOS TestFlight 전체판"
BUILD=""
UPLOAD=1

say()  { printf '\n\033[1;33m▶ %s\033[0m\n' "$*"; }
fail() { printf '\n\033[1;31m✖ %s\033[0m\n' "$*" >&2; exit 1; }

while [ $# -gt 0 ]; do
	case "$1" in
		--no-upload) UPLOAD=0 ;;
		--build) shift; BUILD="${1:-}" ;;
		--preset) shift; PRESET="${1:-}" ;;
		-h|--help) sed -n '2,15p' "$0"; exit 0 ;;
		*) fail "모르는 옵션: $1 (도움말: --help)" ;;
	esac
	shift
done

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GAME="$ROOT/game"
PRESETS="$GAME/export_presets.cfg"

# ── 1. 준비물 확인 ───────────────────────────────────────────
say "준비물 확인"
[ "$(uname)" = "Darwin" ] || fail "macOS에서만 돌릴 수 있어요 (.ipa는 Xcode가 만들어요)."
command -v xcodebuild >/dev/null || fail "xcodebuild가 없어요. App Store에서 Xcode를 깔고 한 번 실행해 주세요."
# Command Line Tools만 골라져 있으면 xcodebuild -version이 실패한다 → 안내하고 멈춤
XV="$(xcodebuild -version 2>/dev/null | head -1 || true)"
[ -n "$XV" ] || fail "xcodebuild가 Xcode를 못 찾아요 (지금: $(xcode-select -p 2>/dev/null)). 한 번만:
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer"
XCODE_MAJOR="$(echo "$XV" | sed -E 's/^Xcode ([0-9]+).*/\1/')"
[ "$XCODE_MAJOR" -ge 16 ] 2>/dev/null || fail "Xcode 16 이상이 필요해요 (지금: $XV). App Store에서 업데이트해 주세요."
xcodebuild -checkFirstLaunchStatus >/dev/null 2>&1 || fail "Xcode 처음 설정이 남았어요. 한 번만:
  sudo xcodebuild -runFirstLaunch   (또는 Xcode를 한 번 열어 약관 동의)"

# Godot 찾기: GODOT 환경 변수 → /Applications → ~/Applications → ~/Downloads
if [ -z "${GODOT:-}" ]; then
	for app in /Applications/Godot*.app "$HOME/Applications"/Godot*.app "$HOME/Downloads"/Godot*.app "$HOME/Downloads"/*/Godot*.app; do
		if [ -x "$app/Contents/MacOS/Godot" ]; then GODOT="$app/Contents/MacOS/Godot"; break; fi
	done
fi

GODOT="${GODOT:-/Applications/Godot.app/Contents/MacOS/Godot}"
[ -x "$GODOT" ] || fail "Godot를 못 찾았어요: $GODOT
  Godot $GODOT_VERSION macOS판 zip을 더블클릭해 풀고 Godot.app을 /Applications 에 두거나, GODOT=/경로/Godot 로 알려 주세요."
# 인터넷에서 받은 앱은 "확인되지 않은 개발자"로 막힐 수 있다 → 격리 표시만 지움(내 계정 파일)
case "$GODOT" in */Contents/MacOS/*) xattr -dr com.apple.quarantine "${GODOT%/Contents/MacOS/*}" 2>/dev/null || true ;; esac
GV="$("$GODOT" --version 2>/dev/null | tail -1)"
case "$GV" in
	"$GODOT_VERSION".stable*) ;;
	*) fail "Godot $GODOT_VERSION 이 필요해요 (지금: $GV). 버전이 다르면 내보내기 템플릿이 안 맞아요." ;;
esac

# 모바일 텍스처(ETC2/ASTC)가 꺼져 있으면 Godot가 이유 없이 "configuration errors"만 낸다
grep -q "^textures/vram_compression/import_etc2_astc=true" "$GAME/project.godot" \
	|| fail "project.godot에 ETC2/ASTC 설정이 없어요 → git pull 해 주세요."
grep -q "^name=\"$PRESET\"$" "$PRESETS" || fail "내보내기 설정 \"$PRESET\" 이 export_presets.cfg 에 없어요."
# 고른 설정 칸의 값 하나 읽기 (export_presets.cfg는 [preset.N] → name=… → [preset.N.options] 순서)
preset_value() {
	awk -v want="$PRESET" -v key="$1" '
		/^\[preset\.[0-9]+\]$/ { inp = 0 }
		$0 == "name=\"" want "\"" { inp = 1 }
		inp && index($0, key "=") == 1 { v = substr($0, length(key) + 2); gsub(/"/, "", v); print v; exit }
	' "$PRESETS"
}
TEAM="$(preset_value application/app_store_team_id)"
BUNDLE="$(preset_value application/bundle_identifier)"
VERSION="$(preset_value application/short_version)"
EXPORT_PATH="$(preset_value export_path)"
[ -n "$TEAM" ] && [ -n "$EXPORT_PATH" ] || fail "\"$PRESET\" 에 팀 ID나 내보낼 경로가 없어요."
OUT="$GAME/$(dirname "$EXPORT_PATH")"
# 기본 빌드 번호는 시각(예 261217.1530): 올릴 때마다 커지고, 숫자 하나가 너무 커지지 않게 둘로 나눈다
[ -n "$BUILD" ] || BUILD="$(date +%y%m%d.%H%M)"
[[ "$BUILD" =~ ^[0-9]+(\.[0-9]+){0,2}$ ]] || fail "빌드 번호는 숫자여야 해요 (예: 7 또는 261217.1530): $BUILD"

AUTH=()
if [ -n "${ASC_KEY_ID:-}" ] || [ -n "${ASC_ISSUER_ID:-}" ] || [ -n "${ASC_KEY_PATH:-}" ]; then
	[ -n "${ASC_KEY_ID:-}" ] && [ -n "${ASC_ISSUER_ID:-}" ] && [ -f "${ASC_KEY_PATH:-}" ] \
		|| fail "API 키를 쓰려면 ASC_KEY_ID·ASC_ISSUER_ID·ASC_KEY_PATH(.p8 파일) 셋 다 필요해요."
	AUTH=(-authenticationKeyPath "$ASC_KEY_PATH" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID")
	LOGIN="App Store Connect API 키 $ASC_KEY_ID"
else
	LOGIN="Xcode에 로그인한 애플 계정"
fi

COMMIT="$(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo '?')"
echo "  설정:   $PRESET"
echo "  앱:     $BUNDLE  버전 $VERSION (빌드 $BUILD)  팀 $TEAM"
echo "  코드:   $COMMIT$( [ -z "$(git -C "$ROOT" status --porcelain 2>/dev/null)" ] || echo '  ※ 커밋 안 한 변경이 있어요')"
echo "  Godot:  $GODOT"
echo "  로그인: $LOGIN"
echo "  결과:   $OUT"

# ── 2. iOS 내보내기 템플릿 ───────────────────────────────────
TPL_DIR="$HOME/Library/Application Support/Godot/export_templates/$GODOT_VERSION.stable"
if [ ! -f "$TPL_DIR/ios.zip" ]; then
	say "iOS 내보내기 템플릿 내려받기 (약 1.2GB, 처음 한 번만)"
	TMP="$(mktemp -d)"
	curl -fL --progress-bar -o "$TMP/templates.tpz" \
		"https://github.com/godotengine/godot/releases/download/$GODOT_VERSION-stable/Godot_v$GODOT_VERSION-stable_export_templates.tpz" \
		|| fail "템플릿을 못 받았어요. 인터넷을 확인하거나 Godot 편집기 ▸ 내보내기 템플릿 관리에서 받아 주세요."
	mkdir -p "$TPL_DIR"
	unzip -p "$TMP/templates.tpz" templates/ios.zip > "$TPL_DIR/ios.zip"
	unzip -p "$TMP/templates.tpz" templates/version.txt > "$TPL_DIR/version.txt"
	rm -rf "$TMP"
fi

# ── 3. Godot → Xcode 프로젝트 ────────────────────────────────
say "Godot로 Xcode 프로젝트 내보내기"
mkdir -p "$GAME/build"
touch "$GAME/build/.gdignore"   # 결과물을 Godot가 리소스로 읽지 않게
rm -rf "$OUT"
mkdir -p "$OUT"
"$GODOT" --headless --path "$GAME" --import >"$GAME/build/godot_import.log" 2>&1 || true
"$GODOT" --headless --path "$GAME" --export-release "$PRESET" "$EXPORT_PATH" >"$OUT/godot_export.log" 2>&1 || true
PROJ="$(ls -d "$OUT"/*.xcodeproj 2>/dev/null | head -1)"
if [ -z "$PROJ" ]; then
	grep -E "ERROR" "$OUT/godot_export.log" | head -20 || true
	fail "Xcode 프로젝트가 안 생겼어요. 로그: $OUT/godot_export.log"
fi
SCHEME="$(basename "$PROJ" .xcodeproj)"
echo "  $PROJ"

# ── 4. 아카이브 ──────────────────────────────────────────────
say "Xcode 아카이브 (몇 분 걸려요)"
ARCHIVE="$OUT/$SCHEME.xcarchive"
if ! xcodebuild -project "$PROJ" -scheme "$SCHEME" -configuration Release \
		-destination "generic/platform=iOS" -archivePath "$ARCHIVE" \
		-allowProvisioningUpdates ${AUTH[@]+"${AUTH[@]}"} \
		DEVELOPMENT_TEAM="$TEAM" CODE_SIGN_STYLE=Automatic CURRENT_PROJECT_VERSION="$BUILD" \
		CODE_SIGN_IDENTITY="Apple Development" PROVISIONING_PROFILE_SPECIFIER= \
		archive >"$OUT/xcode_archive.log" 2>&1; then
	grep -E "error:|Signing|provisioning" "$OUT/xcode_archive.log" | sort -u | head -20 || true
	# 자동 서명은 팀에 기기가 한 대는 있어야 개발용 프로필을 만든다
	if grep -qi "no devices" "$OUT/xcode_archive.log"; then
		echo "→ 팀에 등록된 아이폰이 없어요. 아이폰을 케이블로 Mac에 연결하고(이 컴퓨터 신뢰·개발자 모드 켜기)"
		echo "  Xcode ▸ Window ▸ Devices and Simulators 에 보이면 다시 실행하세요."
	fi
	fail "아카이브 실패. 로그: $OUT/xcode_archive.log
  서명 오류면 Xcode ▸ Settings ▸ Accounts 에 계정이 있는지, 팀이 $TEAM 인지 확인해 주세요."
fi

# ── 5. 업로드(또는 .ipa만) ───────────────────────────────────
if [ "$UPLOAD" = 1 ]; then DEST=upload; say "App Store Connect로 올리기"; else DEST=export; say ".ipa 만들기 (올리지 않음)"; fi
OPTS="$OUT/ExportOptions.plist"
cat >"$OPTS" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key><string>app-store-connect</string>
	<key>destination</key><string>$DEST</string>
	<key>teamID</key><string>$TEAM</string>
	<key>signingStyle</key><string>automatic</string>
	<key>uploadSymbols</key><true/>
	<key>manageAppVersionAndBuildNumber</key><false/>
</dict>
</plist>
EOF
if ! xcodebuild -exportArchive -archivePath "$ARCHIVE" -exportOptionsPlist "$OPTS" \
		-exportPath "$OUT/ipa" -allowProvisioningUpdates ${AUTH[@]+"${AUTH[@]}"} \
		>"$OUT/xcode_export.log" 2>&1; then
	grep -iE "error" "$OUT/xcode_export.log" | sort -u | head -20 || true
	fail "$( [ "$UPLOAD" = 1 ] && echo 업로드 || echo 내보내기 ) 실패. 로그: $OUT/xcode_export.log
  'bundle version must be higher' 이면 --build 로 더 큰 번호를 주세요."
fi

if [ "$UPLOAD" = 1 ]; then
	say "다 올렸어요 — 버전 $VERSION (빌드 $BUILD)"
	echo "  App Store Connect ▸ 액막이 ▸ TestFlight 에서 처리(보통 10~30분)가 끝나면"
	echo "  내부 테스트 그룹에 빌드를 넣고 아이폰 TestFlight 앱으로 설치하세요."
else
	say "만들었어요: $(ls "$OUT"/ipa/*.ipa 2>/dev/null | head -1)"
fi
