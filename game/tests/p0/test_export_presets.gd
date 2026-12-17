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
	assert_false(plist.contains("ITSAppUsesNonExemptEncryption"), "암호화 면제는 Godot가 이미 넣음 — 또 넣으면 Info.plist에 키가 두 번(2026-12-10 실제 내보내기로 확인)")
	assert_true(plist.contains("<string>ko</string>") and plist.contains("<string>en</string>"), "스토어에 한국어·영어로 보이게")
	var names: Dictionary = ProjectSettings.get_setting("application/config/name_localized", {})
	assert_eq(names.get("ko", ""), "액막이", "한국어 기기 홈 화면 이름")
	# iOS 내보내기는 프로젝트 번역 목록에 있는 언어만 <언어>.lproj로 이름을 씀 → 빈 ko 번역을 목록에 둔다
	var locales := []
	for path in ProjectSettings.get_setting("internationalization/locale/translations", PackedStringArray()):
		locales.append((load(path) as Translation).locale)
		# .tres 번역은 켤 때 읽을 로더가 아직 없어 매번 "No loader found" 오류가 났다(2026-12-17) → .po만
		assert_true(path.get_extension() in ["po", "mo"], "켤 때 바로 읽히는 번역 형식: %s" % path)
	assert_has(locales, "ko", "ko.lproj가 생기게")
	for sec in cfg.get_sections():
		if sec.ends_with(".options") and cfg.has_section_key(sec, "application/bundle_identifier"):
			assert_eq(cfg.get_value(sec, "application/bundle_identifier"), "com.jinseong.aekmagi", "%s 번들 ID" % sec)
			assert_eq(cfg.get_value(sec, "application/app_store_team_id"), "WZPKC75Y6Q", "%s 팀 ID" % sec)
			assert_eq(cfg.get_value(sec, "application/min_ios_version"), "15.0", "%s: StoreKit 2는 iOS 15부터" % sec)
	var full_found := false
	for sec in cfg.get_sections():
		if sec.count(".") == 1 and cfg.get_value(sec, "platform") == "iOS" and String(cfg.get_value(sec, "custom_features", "")).split(",").has("full"):
			full_found = true
	assert_true(full_found, "TestFlight 전체판 설정(기능 태그 full)")
	var root := ProjectSettings.globalize_path("res://").path_join("..")
	var listing := FileAccess.get_file_as_string(root.path_join("store/listing.md"))
	assert_true(listing.contains("`%s`" % DataLoader.load_json("res://data/store.json")["product_id"]), "스토어 글의 제품 ID = store.json")
	assert_true(FileAccess.file_exists(root.path_join("docs/privacy/index.html")), "개인정보 처리방침 페이지")


## tools/ios_testflight.sh(Mac 명령 한 줄 업로드)가 부르는 설정이 실제로 있고 전체판이며,
## Release 서명이 자동 서명과 부딪히지 않는다("Apple Distribution" 지정 + 자동 서명 = Xcode 아카이브 오류).
func test_testflight_script_matches_presets() -> void:
	var script := FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://").path_join("../tools/ios_testflight.sh"))
	assert_true(script.length() > 0, "tools/ios_testflight.sh가 있어야 함")
	var m := RegEx.create_from_string('(?m)^PRESET="([^"]+)"').search(script)
	assert_not_null(m, "스크립트에 기본 PRESET이 있어야 함")
	if m == null:
		return
	var cfg := _presets()
	var found := false
	for sec in cfg.get_sections():
		if sec.ends_with(".options") or cfg.get_value(sec, "platform", "") != "iOS":
			continue
		var opts := sec + ".options"
		assert_eq(cfg.get_value(opts, "application/code_sign_identity_release", ""), "Apple Development",
			"%s: 자동 서명과 맞는 Release 서명" % cfg.get_value(sec, "name"))
		if cfg.get_value(sec, "name") == m.get_string(1):
			found = true
			assert_eq(cfg.get_value(sec, "custom_features"), "full", "스크립트 기본은 TestFlight 전체판")
			assert_false(cfg.get_value(opts, "plugins/godot-storekit2", false), "전체판은 결제 플러그인 없이")
	assert_true(found, "스크립트의 PRESET \"%s\"이 export_presets.cfg에 있어야 함" % m.get_string(1))
