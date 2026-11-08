extends GutTest
## QA: export_includes_data — 내보내기 설정(iOS·Windows)마다 data/*.json을 넣고 테스트·테스트 도구는 뺀다.
## (Godot 4.7은 json을 기본으로 넣지만, 기본값이 바뀌어도 기기에서 데이터가 빠지지 않게 명시. 2026-11-08 실제 내보내기로 확인)

func _presets() -> ConfigFile:
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg가 있어야 함")
	return cfg


func test_every_preset_includes_json_and_excludes_tests() -> void:
	var cfg := _presets()
	var names := []
	for sec in cfg.get_sections():
		if sec.count(".") != 1:
			continue   # preset.N 만(옵션 절 제외)
		names.append(cfg.get_value(sec, "name"))
		var inc: String = cfg.get_value(sec, "include_filter", "")
		var exc: String = cfg.get_value(sec, "exclude_filter", "")
		assert_true(inc.contains("*.json"), "%s: json 포함" % names[-1])
		assert_true(exc.contains("tests/*"), "%s: 테스트 제외" % names[-1])
		assert_true(exc.contains("addons/gut/*"), "%s: 테스트 도구 제외" % names[-1])
		assert_true(String(cfg.get_value(sec, "export_path", "")).begins_with("build/"), "%s: 결과물은 build/(git에서 빠짐)" % names[-1])
	assert_has(names, "iOS")
	assert_has(names, "Windows")
