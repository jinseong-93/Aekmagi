extends GutTest
## QA: english_complete — 영어 번역표(data/i18n/en.json)가 게임의 한국어 글(데이터 + 코드의 Lang.t)을 모두 가지고,
## 번역엔 한글이 없고 자리표(%d·%s·{yard}·줄바꿈)가 원문과 같으며, 쓰지 않는 번역이 남지 않고, 글꼴에 모든 글자가 있으며,
## 언어를 바꾸면 데이터·코드 글이 함께 바뀌고 저장되며, 언어 줄은 첫 화면 설정 창에만 있다. (2026-12-08 사용자: "영어 지원 진행해줘")
## 영어 화면이 넘치지 않는지는 P1 전체를 영어로 한 번 더 돌려 본다: AEKMAGI_LANG=en GODOT … gut_cmdln.gd (guides/testing.md)

const TEST_SAVE := "user://test_i18n_save.json"
const SKIP_DIRS := ["res://addons", "res://tests", "res://.godot"]

var catalog: Dictionary
var _orig_path := ""


func before_all() -> void:
	catalog = DataLoader.load_json("res://data/i18n/en.json")


func after_each() -> void:
	if Lang.locale != Lang.SOURCE:
		Lang.set_locale(Lang.SOURCE)
		DataDB.reload()


## 데이터 파일(번역 전 원문)의 한글 글 → 처음 나온 경로
func _data_texts() -> Dictionary:
	var out := {}
	for path in DataLoader.list_data_files():
		if path.begins_with(Lang.CATALOG_DIR):
			continue
		_walk(DataLoader.load_json(path), path, out)
	return out


func _walk(v: Variant, path: String, out: Dictionary) -> void:
	if v is Dictionary:
		for k in v:
			if not str(k).begins_with("_"):
				_walk(v[k], path + "." + str(k), out)
	elif v is Array:
		for x in v:
			_walk(x, path, out)
	elif v is String and Lang.has_hangul(v) and not out.has(v):
		out[v] = path


## 코드의 Lang.t("…") 글 + 설정 창 줄 이름(상수라 Lang.t를 쓰는 곳에서 감쌈)
func _code_texts() -> Dictionary:
	var out := {}
	var re := RegEx.new()
	re.compile("Lang\\.t\\(\"((?:[^\"\\\\]|\\\\.)*)\"(?:, \"([a-z_]+)\")?\\)")
	for file in _gd_files("res://"):
		var src := FileAccess.get_file_as_string(file)
		for m in re.search_all(src):
			var s: String = m.get_string(1).c_unescape()
			if m.get_string(2) != "":
				s = m.get_string(2) + "|" + s   # 자리마다 다른 번역(Lang.t의 ctx)
			if Lang.has_hangul(s):
				out[s] = file
	for row in SettingsPanel.ROWS + SettingsPanel.PC_ROWS:
		out[row[1]] = "SettingsPanel.ROWS"
	return out


func _gd_files(dir: String) -> Array:
	var out := []
	for sub in DirAccess.get_directories_at(dir):
		var p := dir.path_join(sub)
		if not SKIP_DIRS.has(p):
			out.append_array(_gd_files(p))
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() == "gd":
			out.append(dir.path_join(f))
	return out


func test_catalog_has_every_text() -> void:
	var strings: Dictionary = catalog["strings"]
	var missing := []
	var all := _data_texts()
	all.merge(_code_texts())
	for s in all:
		if not strings.has(s):
			missing.append("%s ← %s" % [s.left(30), all[s]])
	assert_eq(missing, [], "번역이 빠진 글")
	var unused := []
	for s in strings:
		if not all.has(s):
			unused.append(s.left(30))
	assert_eq(unused, [], "쓰지 않는 번역(원문이 바뀌었으면 번역도 바꿈)")


func _placeholders(s: String) -> Array:
	var re := RegEx.new()
	re.compile("%(?:%|[-0-9.]*[dsf])|\\{[a-z_]+\\}|\\n")
	var out := []
	for m in re.search_all(s):
		out.append(m.get_string())
	return out


func test_translations_keep_placeholders_and_have_no_korean() -> void:
	var strings: Dictionary = catalog["strings"]
	for src in strings:
		var en: String = strings[src]
		assert_false(Lang.has_hangul(en), "한글이 남음: %s" % en.left(30))
		var original: String = src.get_slice("|", 1) if src.contains("|") else src
		assert_eq(_placeholders(en), _placeholders(original), "자리표가 원문과 같음: %s" % src.left(30))
	for path in catalog.get("by_path", {}):
		assert_false(Lang.has_hangul(catalog["by_path"][path]), path)


func test_fonts_have_every_english_glyph() -> void:
	var body: Font = UiStyle.FONT_FILE
	var title: Font = UiStyle.TITLE_FILE
	var price: String = catalog["strings"][DataLoader.load_json(Store.DATA_PATH)["price_fallback"]]
	var texts: Array = catalog["strings"].values() + catalog.get("by_path", {}).values()
	for t in texts:
		for i in t.length():
			var c: int = t.unicode_at(i)
			if c == 10:
				continue
			# 가격(₩)은 금빛 버튼(송명)에만 나온다
			var f: Font = title if t == price else body
			assert_true(f.has_char(c), "'%s'(%s)에 글자 %s 있음" % [f.resource_path.get_file(), t.left(20), char(c)])


func test_switching_language_changes_data_and_code_text() -> void:
	Lang.set_locale("en")
	DataDB.reload()
	assert_eq(DataDB.guardians["haetae"]["name"], "Haetae")
	assert_eq(DataDB.stages["stage_01"]["name"], "1. Dusk Yard")
	assert_eq(DataDB.layout["ending"]["credits_title"], "Aekmagi", "자리마다 다른 번역(by_path)")
	assert_eq(DataDB.layout["amakki"]["text"], "Ward!")
	assert_eq(Lang.t("마당 고르기"), "Choose Yard")
	assert_eq(Lang.t("표에 없는 글"), "표에 없는 글", "없는 글은 원문 그대로")
	assert_eq(int(DataDB.guardians["haetae"]["cost"]), int(DataLoader.load_json("res://data/guardians.json")["guardians"][1]["cost"]), "수치는 그대로")
	Lang.set_locale("ko")
	DataDB.reload()
	assert_eq(DataDB.guardians["haetae"]["name"], "해태")
	assert_eq(Lang.t("마당 고르기"), "마당 고르기")


func test_language_is_saved_and_applied() -> void:
	_orig_path = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	SaveManager.load_save()
	assert_eq(SaveManager.get_language(), Lang.default_locale(), "고른 적 없으면 기본(에디터·테스트는 한국어, AEKMAGI_LANG이 있으면 그 언어)")
	SaveManager.set_language("en")
	assert_eq(Lang.locale, "en")
	assert_eq(DataDB.spirits["egg_ghost"]["name"], "Egg Ghost")
	SaveManager.load_save()
	assert_eq(SaveManager.get_language(), "en", "저장에 남음")
	SaveManager.set_language("ko")
	assert_eq(DataDB.spirits["egg_ghost"]["name"], "달걀귀신")
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	SaveManager.save_path = _orig_path
	SaveManager.load_save()


func test_language_row_only_on_main_menu_settings() -> void:
	var p := SettingsPanel.new()
	p.allow_language = true
	add_child_autofree(p)
	await wait_process_frames(1)
	assert_not_null(p.language_button, "첫 화면 설정 창엔 언어 줄")
	assert_eq(p.language_button.text, "한국어", "버튼은 지금 언어 제 이름")
	var p2 := SettingsPanel.new()
	add_child_autofree(p2)
	await wait_process_frames(1)
	assert_null(p2.language_button, "판 도중(멈춤 메뉴) 설정 창엔 없음")
	var m: Control = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	await wait_process_frames(2)
	m.settings_button.pressed.emit()
	await wait_process_frames(1)
	var opened: Array = m.get_children().filter(func(c): return c is SettingsPanel)
	assert_eq(opened.size(), 1)
	assert_not_null(opened[0].language_button, "첫 화면에서 연 설정 창")
