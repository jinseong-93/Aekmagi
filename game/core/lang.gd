class_name Lang
extends RefCounted
## 게임 글의 언어(2026-12-08 사용자: "영어 지원 진행해줘" — 출시 계획: 한국어 + 영어).
## 원문은 한국어 그대로 데이터·코드에 둔다. 다른 언어는 data/i18n/<언어>.json의 "한국어 → 번역" 표로 바꾼다.
## - 데이터 글: DataLoader.load_all이 읽을 때 한글이 든 글을 모두 바꾼다(translate_data).
## - 코드 글: Lang.t("…")로 감싼다. 형식 글(%d·%s·{yard})은 바꾼 뒤에 채운다 — 자리표는 번역에도 그대로 있어야 한다(테스트가 확인).
## 표에 없는 글은 한국어로 남는다(테스트가 빠진 글을 잡는다). 판정 로직과는 무관 — 글만 바뀐다.

const CATALOG_DIR := "res://data/i18n"
const LANGS := ["ko", "en"]
const SOURCE := "ko"

static var locale := SOURCE
static var _strings := {}   # 한국어 원문 → 번역
static var _by_path := {}   # "layout.ending.credits_title" → 번역(같은 원문을 자리마다 다르게 옮길 때)


static func set_locale(code: String) -> void:
	locale = code if LANGS.has(code) else SOURCE
	_strings = {}
	_by_path = {}
	if locale != SOURCE:
		var d: Variant = DataLoader.load_json(CATALOG_DIR.path_join(locale + ".json"))
		if d is Dictionary:
			_strings = d.get("strings", {})
			_by_path = d.get("by_path", {})


## 기기 언어가 한국어면 한국어, 아니면 영어. 개발(에디터) 실행·테스트는 늘 한국어(원문)로 시작한다.
## AEKMAGI_LANG 환경 변수(ko/en)가 있으면 그것 — 영어 화면 확인·영어로 테스트 돌리기용.
static func default_locale() -> String:
	var forced := OS.get_environment("AEKMAGI_LANG")
	if LANGS.has(forced):
		return forced
	if OS.has_feature("editor"):
		return SOURCE
	return SOURCE if OS.get_locale_language() == SOURCE else "en"


static func is_source() -> bool:
	return locale == SOURCE


## 코드에 쓴 글 하나를 지금 언어로. ctx: 같은 원문을 자리마다 다르게 옮길 때(표 키 "ctx|원문", 없으면 원문 키).
## 예) 마당 고르기 화면 제목은 Lang.t("마당 고르기", "title") — 버튼 "Choose Yard"와 달리 짧은 제목.
static func t(s: String, ctx: String = "") -> String:
	if locale == SOURCE:
		return s
	if ctx != "" and _strings.has(ctx + "|" + s):
		return str(_strings[ctx + "|" + s])
	return str(_strings.get(s, s))


## 데이터(json에서 읽은 값)의 한글 글을 모두 지금 언어로 — 새 값을 돌려준다. "_"로 시작하는 키(설명)는 건너뛴다.
## path: 파일 이름부터 키를 점으로 이은 것(배열 번호는 뺌) — by_path 표에서 찾는다.
static func translate_data(v: Variant, path: String) -> Variant:
	if locale == SOURCE:
		return v
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = v[k] if str(k).begins_with("_") else translate_data(v[k], path + "." + str(k))
		return out
	if v is Array:
		var arr := []
		for x in v:
			arr.append(translate_data(x, path))
		return arr
	if v is String and has_hangul(v):
		return str(_by_path.get(path, _strings.get(v, v)))
	return v


static func has_hangul(s: String) -> bool:
	for i in s.length():
		var c := s.unicode_at(i)
		if (c >= 0xAC00 and c <= 0xD7A3) or (c >= 0x3131 and c <= 0x318E):
			return true
	return false
