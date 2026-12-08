extends GutTest
## QA: settings_persist_and_apply — 효과음·진동 설정이 저장되고(다시 읽어도 유지), 효과음 끄기는 채널 음소거,
## 진동 끄기는 진동을 막는다. 예전 저장(설정 없음·일부만)은 기본값(켜짐)으로 채운다.
## 설정 창은 첫 화면·잠깐 멈춤 메뉴에서 열리고, 멈춘 동안에도 눌린다.

const TEST_SAVE := "user://test_settings_save.json"
var _orig := ""


func before_each() -> void:
	_orig = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_rm()
	SaveManager.load_save()
	Audio.apply_settings()


func after_each() -> void:
	get_tree().paused = false
	_rm()
	SaveManager.save_path = _orig
	SaveManager.load_save()
	Audio.apply_settings()


func _rm() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func test_defaults_on_and_persist() -> void:
	assert_true(SaveManager.get_setting("sfx"))
	assert_true(SaveManager.get_setting("haptics"))
	SaveManager.set_setting("sfx", false)
	SaveManager.load_save()
	assert_false(SaveManager.get_setting("sfx"), "다시 읽어도 꺼짐")
	assert_true(SaveManager.get_setting("haptics"))


func test_old_save_gets_default_settings() -> void:
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "cleared_stages": ["stage_01"], "settings": {"sfx": false}}))
	f.close()
	SaveManager.load_save()
	assert_false(SaveManager.get_setting("sfx"), "있던 값은 유지")
	assert_true(SaveManager.get_setting("haptics"), "없던 값은 기본(켜짐)")
	assert_true(SaveManager.get_setting("music"), "배경음이 생기기 전 저장도 켜짐")
	assert_true(SaveManager.is_cleared("stage_01"), "진행은 그대로")


func test_sfx_off_mutes_and_haptics_off_blocks() -> void:
	SaveManager.set_setting("sfx", false)
	assert_true(Audio.is_muted(), "효과음 끄기 = 채널 음소거")
	SaveManager.set_setting("sfx", true)
	assert_false(Audio.is_muted())
	SaveManager.set_setting("haptics", false)
	assert_false(Haptics.enabled(), "진동 끄기")
	SaveManager.set_setting("music", false)
	assert_true(Audio.is_music_muted(), "배경음 끄기 = 음악 채널 음소거")
	assert_false(Audio.is_muted(), "효과음은 그대로")
	SaveManager.set_setting("music", true)
	assert_false(Audio.is_music_muted())


func test_panel_toggles() -> void:
	var p := SettingsPanel.new()
	add_child_autofree(p)
	await wait_process_frames(1)
	var b: Button = p.toggles["sfx"]
	assert_eq(b.text, Lang.t("켜짐"))
	b.pressed.emit()
	assert_eq(b.text, Lang.t("꺼짐"), "누르면 꺼짐")
	assert_false(SaveManager.get_setting("sfx"))
	b.pressed.emit()
	assert_true(SaveManager.get_setting("sfx"), "다시 누르면 켜짐")


func test_pause_menu_opens_settings_while_paused() -> void:
	GameState.clear()
	SaveManager.data["tutorial_done"] = true
	var battle: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)
	battle.open_menu()
	var btn: Button = null
	for x in battle.hud.pause_menu.find_children("*", "Button", true, false):
		if x.text == Lang.t("설정"):
			btn = x
	assert_not_null(btn, "잠깐 멈춤 메뉴에 설정")
	btn.pressed.emit()
	var panels: Array = battle.hud.find_children("*", "SettingsPanel", true, false)
	assert_eq(panels.size(), 1, "설정 창 열림")
	assert_true(panels[0].can_process(), "멈춘 동안에도 눌림")
	assert_gt(panels[0].z_index, battle.hud.pause_menu.z_index, "메뉴보다 위")
	get_tree().paused = false


func test_main_menu_has_settings() -> void:
	var m: Control = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	await wait_process_frames(2)
	m.settings_button.pressed.emit()
	assert_eq(m.find_children("*", "SettingsPanel", true, false).size(), 1)


## QA: window_mode_toggles — PC에선 설정 창에 "전체 화면" 줄이 있고(기본은 창 모드), 누르면 저장되고 창에 적용되며,
## F11·Alt+Enter로도 바뀌고 설정 창의 글이 따라간다. 처음 뜨는 창은 화면보다 작다.
## (2026-11-11 사용자: "창모드같은건 못하나" → "진행해줘")
func test_fullscreen_default_off_and_row_toggles() -> void:
	assert_false(SaveManager.get_setting("fullscreen"), "기본은 창 모드")
	assert_true(WindowMode.supported(), "PC(테스트 환경)에선 바꿀 수 있음")
	var p := SettingsPanel.new()
	add_child_autofree(p)
	await wait_process_frames(1)
	var b: Button = p.toggles["fullscreen"]
	assert_eq(b.text, Lang.t("꺼짐"))
	b.pressed.emit()
	assert_true(SaveManager.get_setting("fullscreen"), "누르면 저장됨")
	assert_true(WindowMode.applied_fullscreen, "창에 적용됨")
	assert_eq(b.text, Lang.t("켜짐"))
	SaveManager.load_save()
	assert_true(SaveManager.get_setting("fullscreen"), "다시 읽어도 유지")
	# 줄이 하나 늘어도 닫기 버튼까지 창 안
	var panel: Panel = p.get_child(0)
	for c in panel.get_children():
		assert_lte(c.position.y + c.size.y, panel.size.y, "%s 창 안" % c.name)
	assert_lte(panel.position.y + panel.size.y, p.size.y, "창이 화면 안")


func test_hotkeys_toggle_and_panel_follows() -> void:
	var p := SettingsPanel.new()
	add_child_autofree(p)
	await wait_process_frames(1)
	var f11 := InputEventKey.new()
	f11.keycode = KEY_F11
	f11.pressed = true
	assert_true(WindowMode.is_toggle_key(f11))
	WindowMode._unhandled_key_input(f11)
	assert_true(SaveManager.get_setting("fullscreen"), "F11 → 전체 화면")
	assert_eq(p.toggles["fullscreen"].text, Lang.t("켜짐"), "열려 있는 설정 창의 글도 바뀜")
	var alt_enter := InputEventKey.new()
	alt_enter.keycode = KEY_ENTER
	alt_enter.alt_pressed = true
	alt_enter.pressed = true
	assert_true(WindowMode.is_toggle_key(alt_enter))
	WindowMode._unhandled_key_input(alt_enter)
	assert_false(SaveManager.get_setting("fullscreen"), "Alt+Enter → 다시 창 모드")
	assert_false(WindowMode.applied_fullscreen)
	# 그냥 Enter·누르고 있는 되풀이·떼는 순간은 아님
	var enter := InputEventKey.new()
	enter.keycode = KEY_ENTER
	enter.pressed = true
	assert_false(WindowMode.is_toggle_key(enter))
	f11.echo = true
	assert_false(WindowMode.is_toggle_key(f11))
	f11.echo = false
	f11.pressed = false
	assert_false(WindowMode.is_toggle_key(f11))


func test_first_window_is_smaller_than_design_size() -> void:
	var w := int(ProjectSettings.get_setting("display/window/size/window_width_override"))
	var h := int(ProjectSettings.get_setting("display/window/size/window_height_override"))
	var vw := int(ProjectSettings.get_setting("display/window/size/viewport_width"))
	var vh := int(ProjectSettings.get_setting("display/window/size/viewport_height"))
	assert_gt(w, 0, "처음 창 크기가 정해져 있음")
	assert_lt(w, vw, "FHD 모니터를 꽉 채우지 않음")
	assert_almost_eq(float(w) / h, float(vw) / vh, 0.01, "비율은 그대로(16:9)")


## QA: help_panel_lists_controls — 도움말 창은 조작법(놓기·부적·액막이·거두기·살펴보기·빨리 감기·지는 때)과 별 조건을 보여 주고,
## 글은 창 안·창은 화면 안이며, 멈춤 메뉴(멈춘 동안에도 눌림)와 첫 화면에서 열린다.
## (2026-11-13 사용자: "안 알려 주는 조작이 여럿 있습니다")
func test_help_panel_shows_all_rows_inside_panel() -> void:
	var p := HelpPanel.new()
	add_child_autofree(p)
	await wait_process_frames(1)
	var cfg: Dictionary = DataDB.layout["help"]
	assert_eq(p.rows.size(), cfg["rows"].size() + 1, "조작법 줄 + 별 조건 줄")
	var pad := UiStyle.panel_pad()
	var labels := []
	for r in p.rows:
		labels.append(r[0].text)
		for l in r:
			var sz: Vector2 = l.get_minimum_size()
			assert_gte(l.position.x, pad - 0.5, "'%s' 왼쪽이 단청 띠 안쪽" % l.text.left(8))
			assert_lte(l.position.x + sz.x, p.panel.size.x - pad + 0.5, "'%s' 오른쪽이 단청 띠 안쪽" % l.text.left(8))
			assert_lte(l.position.y + sz.y, p.close_button.position.y, "'%s'가 닫기 버튼 위" % l.text.left(8))
		assert_lte(r[0].position.x + r[0].get_minimum_size().x, r[1].position.x, "'%s' 이름이 설명과 안 겹침" % r[0].text)
	for i in range(1, p.rows.size()):
		var prev: Label = p.rows[i - 1][1]
		assert_gte(p.rows[i][1].position.y, prev.position.y + prev.get_minimum_size().y, "줄끼리 안 겹침")
	for want in [Lang.t("액막이"), Lang.t("거두기"), Lang.t("빨리 감기")]:
		assert_has(labels, want)
	assert_has(labels, cfg["stars_label"])
	var star_line: String = p.rows[-1][1].text
	for c in DataDB.balance["stars"]:
		assert_string_contains(star_line.replace("\n", " "), c["text"], "별 조건이 데이터에서 옴")
	assert_gte(p.panel.position.y, 0.0, "창이 화면 안")
	assert_lte(p.panel.position.y + p.panel.size.y, p.size.y)
	assert_lte(p.close_button.position.y + p.close_button.size.y, p.panel.size.y - 20.0)
	p.close_button.pressed.emit()
	await wait_process_frames(2)
	assert_false(is_instance_valid(p), "닫기를 누르면 사라짐")


func test_help_opens_from_pause_menu_and_main_menu() -> void:
	GameState.clear()
	SaveManager.data["tutorial_done"] = true
	var battle: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)
	battle.open_menu()
	var help_btn: Button = null
	for x in battle.hud.pause_menu.find_children("*", "Button", true, false):
		if x.text == Lang.t("도움말"):
			help_btn = x
	assert_not_null(help_btn, "멈춤 메뉴에 도움말")
	help_btn.pressed.emit()
	await wait_process_frames(1)
	var panels := battle.find_children("*", "HelpPanel", true, false)
	assert_eq(panels.size(), 1, "도움말 창이 열림")
	assert_true(get_tree().paused, "판은 멈춘 채")
	assert_true(panels[0].can_process(), "멈춘 동안에도 눌림")
	assert_gt(panels[0].z_index, battle.hud.pause_menu.z_index, "메뉴보다 위")
	# 멈춤 메뉴 버튼이 하나 늘어도 창 안
	var pp: Panel = battle.hud.pause_panel
	for b in pp.find_children("*", "Button", true, false):
		assert_lte(b.position.y + b.size.y, pp.size.y - UiStyle.panel_pad(), "%s 버튼이 멈춤 창 안" % b.text)
	assert_lte(pp.position.y + pp.size.y, battle.lay.viewport_size.y, "멈춤 창이 화면 안")
	get_tree().paused = false
	var m: Control = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	await wait_process_frames(2)
	assert_false(m.help_button.get_global_rect().intersects(m.codex_button.get_global_rect()), "도움말·도감 버튼이 안 겹침")
	m.help_button.pressed.emit()
	await wait_process_frames(1)
	assert_eq(m.find_children("*", "HelpPanel", true, false).size(), 1, "첫 화면에서도 열림")
