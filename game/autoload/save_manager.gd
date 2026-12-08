extends Node
## 로컬 저장(user://save.json). 서버 없음.

const DEFAULT_PATH := "user://save.json"

var save_path := DEFAULT_PATH  # 테스트는 다른 경로로 바꿔 진짜 저장을 건드리지 않는다
const SAVE_VERSION := 1

var data: Dictionary = {}

signal settings_changed


func _ready() -> void:
	load_save()
	apply_language()


## 저장된 언어(없으면 기기 언어)로 글을 바꾼다 — 데이터는 다시 읽는다(2026-12-08 영어 지원).
func apply_language() -> void:
	var code := get_language()
	if code == Lang.locale:
		return
	Lang.set_locale(code)
	DataDB.reload()


## 고른 언어("ko"/"en"). 고른 적 없으면 기기 언어.
func get_language() -> String:
	var code := str(data.get("language", ""))
	return code if Lang.LANGS.has(code) else Lang.default_locale()


func set_language(code: String) -> void:
	data["language"] = code
	save()
	apply_language()
	settings_changed.emit()


func default_data() -> Dictionary:
	return {"version": SAVE_VERSION, "cleared_stages": [], "tutorial_done": false, "settings": default_settings(), "stars": {}, "seen_intros": [], "met_spirits": [], "lessons_done": []}


## 설정 기본값(배경음·효과음·진동 모두 켜짐, 전체 화면은 꺼짐 = 창 모드). 예전 저장 파일에 없거나 일부만 있으면 이 값으로 채운다.
static func default_settings() -> Dictionary:
	return {"music": true, "sfx": true, "haptics": true, "fullscreen": false}


func get_setting(key: String) -> bool:
	return bool(data.get("settings", {}).get(key, default_settings().get(key, true)))


func set_setting(key: String, on: bool) -> void:
	if not data.has("settings"):
		data["settings"] = default_settings()
	data["settings"][key] = on
	save()
	settings_changed.emit()


## 읽는 순서: 저장 파일 → (바꿔치기 도중 꺼졌으면) 다 쓴 임시 파일 → 바로 앞 저장본(.bak). 읽을 수 있는 첫 것을 쓴다.
## (2026-11-24 사용자: "진행하자" — 저장 파일이 깨지면 1판부터 다시 시작하던 것)
var restored_from := ""   # 저장 파일 대신 되살린 곳(".tmp" / ".bak"), 아니면 "" (테스트·확인용)


func load_save() -> void:
	data = default_data()
	restored_from = ""
	var found := false
	# 저장 파일도 임시 파일도 없으면 새로 시작(지운 저장을 백업으로 되살리지 않음). 바꿔치기 도중 꺼졌으면 .tmp가 있다.
	if not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path + ".tmp"):
		return
	for suffix in ["", ".tmp", ".bak"]:
		var parsed: Variant = _read(save_path + suffix)
		if parsed is Dictionary:
			data.merge(parsed, true)
			found = true
			restored_from = suffix
			break
	var st := default_settings()
	st.merge(data.get("settings", {}) if data.get("settings") is Dictionary else {}, true)   # 일부만 있어도 나머지는 기본값
	data["settings"] = st
	if found and restored_from != "":
		push_warning("SaveManager: 저장 파일을 못 읽어 %s에서 되살렸습니다." % restored_from)
		save()   # 되살린 내용으로 저장 파일을 다시 씀
	elif not found and _any_exists():
		push_warning("SaveManager: 저장 파일과 백업이 모두 깨져 기본값으로 시작합니다.")


static func _read(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	var json := JSON.new()   # parse_string은 깨진 글에 엔진 오류를 찍어서, 조용히 실패하는 쪽으로
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		return null
	return json.data


func _any_exists() -> bool:
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(save_path + suffix):
			return true
	return false


func is_cleared(stage_id: String) -> bool:
	return data["cleared_stages"].has(stage_id)


## 이 마당에서 받은 별(조건마다 true/false). 한 번 받은 별은 계속 남는다(판마다 가장 좋은 것을 합침).
func get_stars(stage_id: String, n: int = 3) -> Array:
	var got: Array = data.get("stars", {}).get(stage_id, [])
	var out := []
	for i in n:
		out.append(i < got.size() and bool(got[i]))
	return out


## 새로 받은 별이 있으면 저장하고 true.
func record_stars(stage_id: String, earned: Array) -> bool:
	if not data.has("stars") or not data["stars"] is Dictionary:
		data["stars"] = {}
	var old := get_stars(stage_id, earned.size())
	var merged := []
	var changed := false
	for i in earned.size():
		merged.append(old[i] or bool(earned[i]))
		changed = changed or (merged[i] and not old[i])
	if changed:
		data["stars"][stage_id] = merged
		save()
	return changed


## 새 잡귀·수호물 소개를 이미 봤는지(로드맵 2c).
func has_seen_intro(id: String) -> bool:
	return data.get("seen_intros", []).has(id)


func mark_intro_seen(id: String) -> void:
	if not data.get("seen_intros") is Array:
		data["seen_intros"] = []
	if not data["seen_intros"].has(id):
		data["seen_intros"].append(id)
		save()


## 도감(로드맵 2d): 판에서 한 번이라도 나온 잡귀. 판이 끝나거나 화면을 떠날 때 한꺼번에 저장.
func mark_met(ids: Array) -> void:
	if not data.get("met_spirits") is Array:
		data["met_spirits"] = []
	var changed := false
	for id in ids:
		if not data["met_spirits"].has(id):
			data["met_spirits"].append(id)
			changed = true
	if changed:
		save()


func has_met_spirit(id: String) -> bool:
	return data.get("met_spirits", []).has(id) or has_seen_intro(id)


## 수호물은 그 카드가 열린 마당에 들어갈 수 있으면 만난 것.
func has_met_guardian(id: String, guardians: Dictionary, stage_order: Array) -> bool:
	var n := int(guardians[id]["unlock_stage"])
	return n <= 1 or (n - 1 <= stage_order.size() and is_unlocked(stage_order[n - 1], stage_order))


func total_stars() -> int:
	var n := 0
	for id in data.get("stars", {}):
		for e in data["stars"][id]:
			n += int(bool(e))
	return n


func mark_cleared(stage_id: String) -> void:
	if not is_cleared(stage_id):
		data["cleared_stages"].append(stage_id)
		save()


## 튜토리얼: 끝까지 봤거나 건너뛰면 다시 안 나온다.
func is_tutorial_done() -> bool:
	return bool(data.get("tutorial_done", false))


func mark_tutorial_done() -> void:
	if not is_tutorial_done():
		data["tutorial_done"] = true
		save()


## 짧은 안내(tutorial.json lessons — 2판 장승 등): 끝까지 봤거나 건너뛰면 다시 안 나온다.
func is_lesson_done(id: String) -> bool:
	return data.get("lessons_done", []).has(id)


func mark_lesson_done(id: String) -> void:
	if not data.get("lessons_done") is Array:
		data["lessons_done"] = []
	if not data["lessons_done"].has(id):
		data["lessons_done"].append(id)
		save()


## 열린 스테이지: 첫 스테이지, 또는 바로 앞 스테이지를 깬 스테이지.
func is_unlocked(stage_id: String, stage_order: Array) -> bool:
	var i := stage_order.find(stage_id)
	return i == 0 or (i > 0 and is_cleared(stage_order[i - 1]))


func save() -> void:
	# 임시 파일에 쓴 뒤 바꿔치기 — 쓰는 도중 앱이 꺼져도 기존 저장이 남도록.
	var tmp_path := save_path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: 저장 실패 (%s)" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	# 지금 저장 파일은 바로 앞 저장본(.bak)으로 옮기고, 다 쓴 임시 파일을 저장 파일로.
	# 덮어쓰기 이름 바꾸기에 기대지 않음(Windows) — 어느 순간에 꺼져도 셋 중 하나는 온전히 남는다.
	var main_abs := ProjectSettings.globalize_path(save_path)
	var bak_abs := ProjectSettings.globalize_path(save_path + ".bak")
	if FileAccess.file_exists(save_path) and _read(save_path) is Dictionary:
		if FileAccess.file_exists(save_path + ".bak"):
			DirAccess.remove_absolute(bak_abs)
		DirAccess.rename_absolute(main_abs, bak_abs)
	elif FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(main_abs)   # 깨진 저장 파일은 백업으로 남기지 않음
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), main_abs)


## 하던 판(2026-11-24): 판에 들어가면 적고, 판이 끝나거나 메뉴로 나가면 지운다. 앱이 꺼지거나 튕기면 남아 있어
## 다음에 켤 때 첫 화면이 "N판을 하던 중이었어요. 다시 할까요?"를 묻는다. 그 판을 처음부터 다시(판 도중 상태는 안 남김).
func set_in_progress(stage_id: String, cards: Array) -> void:
	data["in_progress"] = {"stage": stage_id, "cards": cards.duplicate()}
	save()


func clear_in_progress() -> void:
	if data.get("in_progress") is Dictionary:
		data.erase("in_progress")
		save()


## 남아 있는 하던 판({stage, cards}) — 없거나 지금 데이터에 없는 판이면 빈 Dictionary.
func get_in_progress(stage_order: Array) -> Dictionary:
	var p: Variant = data.get("in_progress")
	if not p is Dictionary or not stage_order.has(str(p.get("stage", ""))) or not is_unlocked(str(p["stage"]), stage_order):
		return {}
	return p
