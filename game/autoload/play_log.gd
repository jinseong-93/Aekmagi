extends Node
## 플레이 기록(2026-11-26 사용자: "플레이 기록 진행해줘"). 지인 플레이테스트에서 "어땠어?"보다 정확한 숫자를 받기 위해
## 판이 끝날 때마다(이김·짐·다시 하기·메뉴로 나감·판 도중 꺼짐) 한 줄(JSON)을 user://play_log.jsonl에 덧붙인다.
## 판 결과와 무관(읽기만). 설정 창의 "기록 내보내기"로 복사해 보내면 tools/play_log_report.py가 판별로 정리한다.

const VERSION := 1
var log_path := "user://play_log.jsonl"   # 테스트가 바꿈


func _ready() -> void:
	_log_closed_last_time()


## 지난번에 판 도중 꺼졌으면(하던 판 기록이 남아 있으면) 그 판을 "closed"로 한 번만 남긴다.
func _log_closed_last_time() -> void:
	var p := SaveManager.get_in_progress(DataDB.stage_order)
	if p.is_empty() or p.get("logged", false):
		return
	append({"stage": str(p["stage"]), "try": int(p.get("try", 0)), "result": "closed", "cards": p.get("cards", [])})
	p["logged"] = true
	SaveManager.save()


## 이 판의 몇 번째 도전인지(판에 들어갈 때마다 1씩, 저장됨).
func next_try(stage_id: String) -> int:
	var tries: Dictionary = SaveManager.data.get("tries", {}) if SaveManager.data.get("tries") is Dictionary else {}
	var n := int(tries.get(stage_id, 0)) + 1
	tries[stage_id] = n
	SaveManager.data["tries"] = tries
	return n


func append(rec: Dictionary) -> void:
	var r := rec.duplicate()
	r["v"] = VERSION
	r["at"] = Time.get_datetime_string_from_system()
	var f: FileAccess
	if FileAccess.file_exists(log_path):
		f = FileAccess.open(log_path, FileAccess.READ_WRITE)
		if f:
			f.seek_end()
	else:
		f = FileAccess.open(log_path, FileAccess.WRITE)
	if f == null:
		push_warning("PlayLog: 기록 실패 (%s)" % error_string(FileAccess.get_open_error()))
		return
	f.store_line(JSON.stringify(r))
	f.close()


func read_lines() -> Array:
	var out := []
	if not FileAccess.file_exists(log_path):
		return out
	for line in FileAccess.get_file_as_string(log_path).split("\n", false):
		var d: Variant = JSON.parse_string(line)
		if d is Dictionary:
			out.append(d)
	return out


## 내보내기: 기록 전체를 클립보드에 복사하고(메신저로 붙여 보내기), PC면 기록 파일이 있는 폴더를 연다. 복사한 판 수를 돌려줌.
func export_to_clipboard(open_folder: bool = true) -> int:
	var text := FileAccess.get_file_as_string(log_path) if FileAccess.file_exists(log_path) else ""
	DisplayServer.clipboard_set(text)
	if open_folder and OS.has_feature("pc") and not OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		OS.shell_open(ProjectSettings.globalize_path(log_path.get_base_dir()))
	return read_lines().size()
