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
	assert_eq(b.text, "켜짐")
	b.pressed.emit()
	assert_eq(b.text, "꺼짐", "누르면 꺼짐")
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
		if x.text == "설정":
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
