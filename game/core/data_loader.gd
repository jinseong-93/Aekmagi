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
		"balance": _load_text_data("balance", errors),
		"layout": _load_text_data("layout", errors),
		"guardians": _index_by_id(_load_text_data("guardians", errors).get("guardians", [])),
		"spirits": _index_by_id(_load_text_data("spirits", errors).get("spirits", [])),
		"tutorial": _load_text_data("tutorial", errors),
		"stages": {},
	}
	var stage_dir := DATA_DIR.path_join("stages")
	for file in DirAccess.get_files_at(stage_dir):
		if file.get_extension() == "json":
			var stage: Dictionary = _dict_or_empty(Lang.translate_data(load_json(stage_dir.path_join(file), errors), "stage"))
			if stage.has("id"):
				out["stages"][stage["id"]] = stage
	# 도전 판(challenge_XX, 2026-11-26)은 차례(stage_order)에 넣지 않는다 — 다음 마당·별 합계·마지막 판 판정이 그대로
	var order: Array = out["stages"].keys().filter(func(id): return not is_challenge(id))
	order.sort_custom(func(a, b): return stage_number(a) < stage_number(b))
	out["stage_order"] = order
	var challenges: Array = out["stages"].keys().filter(func(id): return is_challenge(id))
	challenges.sort_custom(func(a, b): return stage_number(a) < stage_number(b))
	out["challenge_order"] = challenges
	# 카드는 스테이지 파일에 적지 않으면 "해금된 수호물 전부"(guardians.unlock_stage <= 스테이지 번호)
	for id in order:
		var stage: Dictionary = out["stages"][id]
		if not stage.has("cards"):
			stage["cards"] = cards_for_stage(stage_number(id), out["guardians"])
	# 도전 판 카드: 그 마당 마지막 판까지 열린 수호물 전부(출진 준비에서 고름)
	for id in challenges:
		var stage: Dictionary = out["stages"][id]
		if not stage.has("cards"):
			stage["cards"] = cards_for_stage(last_number_of_yard(str(stage.get("yard", "folk")), order, out["stages"]), out["guardians"])
	for e in errors:
		push_error("DataLoader: " + e)
	return out


## 출진 준비 추천 카드(2026-11-09 마당 2 — 카드가 loadout_max보다 많을 때). 사람의 기본 선택과 봇이 같은 규칙을 쓴다:
## ① 부적을 만드는 카드 ② 기본 공격 카드(가장 먼저 열린 shoot) ③ 이 스테이지 잡귀를 푸는 카드(spirits.countered_by, 처음 나오는 순서)
## ④ 남은 자리는 가장 최근에 열린 카드부터. 결과는 열린 순서로 정렬.
static func recommend_loadout(stage: Dictionary, guardians: Dictionary, spirits: Dictionary, max_n: int) -> Array:
	var cards: Array = stage["cards"]
	if cards.size() <= max_n:
		return cards.duplicate()
	var picked: Array = []
	# 스테이지가 추천을 적어 두었으면 그것부터(도전 판 — 2026-11-26: 규칙 추천은 벽을 빼먹어 봇 0/8)
	for id in stage.get("recommend", []):
		if picked.size() < max_n and cards.has(id) and not picked.has(id):
			picked.append(id)
	var add := func(id: String) -> void:
		if picked.size() < max_n and cards.has(id) and not picked.has(id):
			picked.append(id)
	var by_unlock := cards.duplicate()
	by_unlock.sort_custom(func(a, b): return int(guardians[a]["unlock_stage"]) < int(guardians[b]["unlock_stage"]))
	for id in by_unlock:
		if _has_ability(guardians[id], "produce"):
			add.call(id)
			break
	for id in by_unlock:
		if _has_ability(guardians[id], "shoot") and not _has_ability(guardians[id], "slow"):
			add.call(id)
			break
	var seen: Array = []
	for ev in stage.get("spawns", []):
		if not seen.has(ev["spirit"]):
			seen.append(ev["spirit"])
	# 잡귀마다 푸는 카드 하나(countered_by에서 이 판에 있는 첫 번째) — 둘 다 넣으면(혼불: 장승·체) 다른 잡귀를 푸는 카드가
	# 6장에서 밀려났음(2026-11-26 26판: 방상시가 빠져 구미호가 담장까지)
	for sid in seen:
		for id in spirits.get(sid, {}).get("countered_by", []):
			if cards.has(id):
				add.call(id)
				break
	for i in range(by_unlock.size() - 1, -1, -1):
		add.call(by_unlock[i])
	picked.sort_custom(func(a, b): return by_unlock.find(a) < by_unlock.find(b))
	return picked


static func _has_ability(def: Dictionary, type: String) -> bool:
	for a in def.get("abilities", []):
		if a["type"] == type:
			return true
	return false


## "stage_03" → 3 (도전 판 "challenge_02" → 2: 번호는 도전 판끼리의 차례일 뿐 — 해금·소개에 쓰지 않는다)
static func stage_number(stage_id: String) -> int:
	return int(stage_id.get_slice("_", 1))


## 별로 여는 도전 판인지(2026-11-26).
static func is_challenge(stage_id: String) -> bool:
	return stage_id.begins_with("challenge_")


## 그 마당의 마지막 판 번호.
static func last_number_of_yard(yard: String, order: Array, stages: Dictionary) -> int:
	var n := 0
	for id in order:
		if str(stages[id].get("yard", "folk")) == yard:
			n = maxi(n, stage_number(id))
	return n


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


## data/<name>.json을 읽어 지금 언어로 바꾼 것(Lang — 한국어면 그대로).
static func _load_text_data(name: String, errors: PackedStringArray) -> Dictionary:
	return _dict_or_empty(Lang.translate_data(load_json(DATA_DIR.path_join(name + ".json"), errors), name))


static func _dict_or_empty(v: Variant) -> Dictionary:
	return v if v is Dictionary else {}


static func _index_by_id(list: Array) -> Dictionary:
	var out := {}
	for entry in list:
		if entry is Dictionary and entry.has("id"):
			out[entry["id"]] = entry
	return out
