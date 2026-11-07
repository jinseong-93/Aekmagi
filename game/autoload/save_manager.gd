extends Node
## 로컬 저장(user://save.json). 서버 없음.

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 1

var data: Dictionary = {}


func _ready() -> void:
	load_save()


func default_data() -> Dictionary:
	return {"version": SAVE_VERSION, "cleared_stages": []}


func load_save() -> void:
	data = default_data()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE_PATH))
	if parsed is Dictionary:
		data.merge(parsed, true)
	else:
		push_warning("SaveManager: 저장 파일이 깨져 기본값으로 시작합니다.")


func save() -> void:
	# 임시 파일에 쓴 뒤 바꿔치기 — 쓰는 도중 앱이 꺼져도 기존 저장이 남도록.
	var tmp_path := SAVE_PATH + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: 저장 실패 (%s)" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	DirAccess.rename_absolute(tmp_path, SAVE_PATH)
