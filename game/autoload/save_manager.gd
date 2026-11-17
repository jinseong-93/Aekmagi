extends Node
## 로컬 저장(user://save.json). 서버 없음.

const DEFAULT_PATH := "user://save.json"

var save_path := DEFAULT_PATH  # 테스트는 다른 경로로 바꿔 진짜 저장을 건드리지 않는다
const SAVE_VERSION := 1

var data: Dictionary = {}

signal settings_changed


func _ready() -> void:
	load_save()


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


func load_save() -> void:
	data = default_data()
	if not FileAccess.file_exists(save_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if parsed is Dictionary:
		data.merge(parsed, true)
		var st := default_settings()
		st.merge(data.get("settings", {}) if data.get("settings") is Dictionary else {}, true)   # 일부만 있어도 나머지는 기본값
		data["settings"] = st
	else:
		push_warning("SaveManager: 저장 파일이 깨져 기본값으로 시작합니다.")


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
	DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp_path), ProjectSettings.globalize_path(save_path))
