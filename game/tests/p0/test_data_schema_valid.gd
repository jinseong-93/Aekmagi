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
