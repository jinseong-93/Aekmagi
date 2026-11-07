extends GutTest
## QA: data_schema_valid — 모든 data/*.json이 스키마를 통과한다.


func test_data_schema_valid() -> void:
	var files := DataLoader.list_data_files()
	assert_gt(files.size(), 0, "data/ 에 JSON 파일이 하나도 없음")
	for path in files:
		var errors := DataLoader.validate_file(path)
		assert_eq(errors.size(), 0, "%s\n  %s" % [path, "\n  ".join(errors)])


func test_every_data_file_has_schema() -> void:
	for path in DataLoader.list_data_files():
		var schema_path := DataLoader.schema_path_for(path)
		assert_true(FileAccess.file_exists(schema_path), "%s 의 스키마 %s 가 없음" % [path, schema_path])


# 검사기가 실제로 잘못된 데이터를 잡는지 확인 — 아무것도 안 잡는 검사기도 위 테스트는 통과하므로.
func test_validator_rejects_bad_data() -> void:
	var schema := {
		"type": "object",
		"required": ["id", "cost"],
		"additionalProperties": false,
		"properties": {
			"id": {"type": "string", "pattern": "^[a-z_]+$"},
			"cost": {"type": "integer", "minimum": 0},
		},
	}
	assert_eq(JsonSchema.validate({"id": "haetae", "cost": 100.0}, schema).size(), 0, "정상 데이터는 통과")
	assert_gt(JsonSchema.validate({"id": "haetae"}, schema).size(), 0, "필수 항목 빠짐")
	assert_gt(JsonSchema.validate({"id": "haetae", "cost": -1.0}, schema).size(), 0, "최솟값 미만")
	assert_gt(JsonSchema.validate({"id": "haetae", "cost": 7.5}, schema).size(), 0, "정수 자리에 소수")
	assert_gt(JsonSchema.validate({"id": "Haetae!", "cost": 1.0}, schema).size(), 0, "id 형식 위반")
	assert_gt(JsonSchema.validate({"id": "haetae", "cost": 1.0, "hpp": 3.0}, schema).size(), 0, "오타 항목")
	assert_gt(JsonSchema.validate({}, {"type": "object", "maxItems": 3}).size(), 0, "지원 안 하는 키워드")


func test_datadb_loaded_guardians() -> void:
	assert_eq(DataDB.get_guardian("haetae").get("cost"), 100.0, "DataDB가 해태 비용을 읽음")


func test_every_ability_in_data_is_implemented() -> void:
	var defs := DataLoader.load_all()
	for id in defs["guardians"]:
		for ability in defs["guardians"][id]["abilities"]:
			assert_true(AbilityFactory.is_implemented(ability["type"]), "%s: 능력 '%s' 구현 없음" % [id, ability["type"]])
			assert_eq(AbilityFactory.missing_params(ability).size(), 0, "%s: 빠진 값 %s" % [id, AbilityFactory.missing_params(ability)])
	for id in defs["spirits"]:
		for ability in defs["spirits"][id].get("abilities", []):
			if ability["type"] == "split":
				assert_true(defs["spirits"].has(ability["into"]), "%s: 분열해 나올 잡귀 '%s' 없음" % [id, ability["into"]])
				assert_true(defs["layout"]["placeholder_colors"].has(ability["into"]), "%s: 대체 색 없음" % ability["into"])
			assert_true(AbilityFactory.is_implemented(ability["type"]), "%s: 능력 '%s' 구현 없음" % [id, ability["type"]])
			assert_eq(AbilityFactory.missing_params(ability).size(), 0, "%s: 빠진 값 %s" % [id, AbilityFactory.missing_params(ability)])


func test_stage_references_exist() -> void:
	var defs := DataLoader.load_all()
	var rows: int = defs["balance"]["grid"]["rows"]
	for stage_id in defs["stages"]:
		var stage: Dictionary = defs["stages"][stage_id]
		for card in stage["cards"]:
			assert_true(defs["guardians"].has(card), "%s: 없는 카드 %s" % [stage_id, card])
			assert_true(defs["layout"]["placeholder_colors"].has(card), "%s: 대체 색 없음" % card)
		for ev in stage["spawns"]:
			assert_true(defs["spirits"].has(ev["spirit"]), "%s: 없는 잡귀 %s" % [stage_id, ev["spirit"]])
			assert_true(defs["layout"]["placeholder_colors"].has(ev["spirit"]), "%s: 대체 색 없음" % ev["spirit"])
			if ev.has("lane"):
				assert_lt(int(ev["lane"]), rows, "%s: 줄 번호 범위 밖" % stage_id)
