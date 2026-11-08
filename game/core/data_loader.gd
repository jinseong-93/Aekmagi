class_name DataLoader
extends RefCounted
## data/ 폴더의 JSON을 읽고 스키마와 짝짓는다. 노드를 쓰지 않는다(테스트에서도 그대로 사용).

const DATA_DIR := "res://data"
const SCHEMA_DIR := "res://data/schemas"


## data/ 아래 모든 .json 경로 (schemas/ 제외).
static func list_data_files(dir_path: String = DATA_DIR) -> PackedStringArray:
	var out := PackedStringArray()
	for file in DirAccess.get_files_at(dir_path):
		if file.get_extension() == "json":
			out.append(dir_path.path_join(file))
	for sub in DirAccess.get_directories_at(dir_path):
		if dir_path.path_join(sub) == SCHEMA_DIR:
			continue
		out.append_array(list_data_files(dir_path.path_join(sub)))
	return out


## 데이터 파일 하나에 맞는 스키마 경로.
## data/guardians.json → schemas/guardians.schema.json
## data/stages/stage_01.json → schemas/stage.schema.json (하위 폴더는 폴더 이름의 단수형)
static func schema_path_for(data_path: String) -> String:
	var parent := data_path.get_base_dir()
	if parent == DATA_DIR:
		return SCHEMA_DIR.path_join(data_path.get_file().get_basename() + ".schema.json")
	var folder := parent.get_file()
	return SCHEMA_DIR.path_join(folder.trim_suffix("s") + ".schema.json")


## JSON 파일을 읽는다. 실패하면 null과 함께 error_out에 이유를 담는다.
static func load_json(path: String, error_out: PackedStringArray = PackedStringArray()) -> Variant:
	if not FileAccess.file_exists(path):
		error_out.append("%s: 파일 없음" % path)
		return null
	var json := JSON.new()
	var err := json.parse(FileAccess.get_file_as_string(path))
	if err != OK:
		error_out.append("%s:%d: JSON 문법 오류 — %s" % [path, json.get_error_line(), json.get_error_message()])
		return null
	return json.data


## 파일 하나를 짝 스키마로 검사. 통과하면 빈 배열.
static func validate_file(data_path: String) -> PackedStringArray:
	var errors := PackedStringArray()
	var data: Variant = load_json(data_path, errors)
	var schema: Variant = load_json(schema_path_for(data_path), errors)
	if not errors.is_empty():
		return errors
	if not schema is Dictionary:
		errors.append("%s: 스키마 최상위가 객체가 아님" % schema_path_for(data_path))
		return errors
	for e in JsonSchema.validate(data, schema):
		errors.append("%s %s" % [data_path, e])
	return errors


## 게임에 필요한 데이터를 한 번에 읽는다. DataDB(게임)와 테스트·봇이 같은 함수를 쓴다.
## 반환: { balance, layout, guardians{id→def}, spirits{id→def}, tutorial, stages{id→def} }
static func load_all() -> Dictionary:
	var errors := PackedStringArray()
	var out := {
		"balance": _dict_or_empty(load_json(DATA_DIR.path_join("balance.json"), errors)),
		"layout": _dict_or_empty(load_json(DATA_DIR.path_join("layout.json"), errors)),
		"guardians": _index_by_id(_dict_or_empty(load_json(DATA_DIR.path_join("guardians.json"), errors)).get("guardians", [])),
		"spirits": _index_by_id(_dict_or_empty(load_json(DATA_DIR.path_join("spirits.json"), errors)).get("spirits", [])),
		"tutorial": _dict_or_empty(load_json(DATA_DIR.path_join("tutorial.json"), errors)),
		"stages": {},
	}
	var stage_dir := DATA_DIR.path_join("stages")
	for file in DirAccess.get_files_at(stage_dir):
		if file.get_extension() == "json":
			var stage: Dictionary = _dict_or_empty(load_json(stage_dir.path_join(file), errors))
			if stage.has("id"):
				out["stages"][stage["id"]] = stage
	var order: Array = out["stages"].keys()
	order.sort_custom(func(a, b): return stage_number(a) < stage_number(b))
	out["stage_order"] = order
	# 카드는 스테이지 파일에 적지 않으면 "해금된 수호물 전부"(guardians.unlock_stage <= 스테이지 번호)
	for id in order:
		var stage: Dictionary = out["stages"][id]
		if not stage.has("cards"):
			stage["cards"] = cards_for_stage(stage_number(id), out["guardians"])
	for e in errors:
		push_error("DataLoader: " + e)
	return out


## "stage_03" → 3
static func stage_number(stage_id: String) -> int:
	return int(stage_id.get_slice("_", 1))


## 이 스테이지에서 쓸 수 있는 카드: 해금 순서, 같으면 비용 순.
static func cards_for_stage(number: int, guardians: Dictionary) -> Array:
	var ids: Array = []
	for id in guardians:
		if int(guardians[id]["unlock_stage"]) <= number:
			ids.append(id)
	ids.sort_custom(func(a, b):
		var ua := int(guardians[a]["unlock_stage"])
		var ub := int(guardians[b]["unlock_stage"])
		return ua < ub if ua != ub else int(guardians[a]["cost"]) < int(guardians[b]["cost"]))
	return ids


## 이 스테이지를 깨면 새로 해금되는 수호물 id 목록.
static func unlocks_after(number: int, guardians: Dictionary) -> Array:
	var ids: Array = []
	for id in guardians:
		if int(guardians[id]["unlock_stage"]) == number + 1:
			ids.append(id)
	return ids


static func _dict_or_empty(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func _index_by_id(list: Array) -> Dictionary:
	var out := {}
	for entry in list:
		if entry is Dictionary and entry.has("id"):
			out[entry["id"]] = entry
	return out
