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
