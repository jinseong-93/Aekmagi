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


## QA: store_listing_ready — iOS는 암호화 면제·한국어/영어를 Info.plist에 밝히고, 홈 화면 이름은 한국어 기기에서 "액막이",
## 스토어 글·개인정보 처리방침 파일이 있고 앱 안 구입 제품 ID가 data/store.json과 같다. (2026-12-09)
func test_ios_store_metadata() -> void:
	var cfg := _presets()
	var plist: String = cfg.get_value("preset.0.options", "application/additional_plist_content", "")
	assert_eq(cfg.get_value("preset.0", "platform"), "iOS")
	assert_true(plist.contains("<key>ITSAppUsesNonExemptEncryption</key><false/>"), "암호화 면제(업로드마다 안 묻게)")
	assert_true(plist.contains("<string>ko</string>") and plist.contains("<string>en</string>"), "스토어에 한국어·영어로 보이게")
	var names: Dictionary = ProjectSettings.get_setting("application/config/name_localized", {})
	assert_eq(names.get("ko", ""), "액막이", "한국어 기기 홈 화면 이름")
	var root := ProjectSettings.globalize_path("res://").path_join("..")
	var listing := FileAccess.get_file_as_string(root.path_join("store/listing.md"))
	assert_true(listing.contains("`%s`" % DataLoader.load_json("res://data/store.json")["product_id"]), "스토어 글의 제품 ID = store.json")
	assert_true(FileAccess.file_exists(root.path_join("docs/privacy/index.html")), "개인정보 처리방침 페이지")
