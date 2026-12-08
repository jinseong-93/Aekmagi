extends GutTest
## QA: intro_card_once — 새 잡귀·새 수호물이 처음 나오는 마당에 들어가면 판 시작 전에 소개가 뜨고,
## 읽는 동안 판이 흐르지 않으며, "알겠어요"로 닫으면 판이 흐르고 다시는 안 나온다. 1스테이지(튜토리얼)엔 없음.

const TEST_SAVE := "user://test_intro_save.json"
var _orig := ""


func before_each() -> void:
	_orig = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_rm()
	SaveManager.load_save()
	SaveManager.data["tutorial_done"] = true
	GameState.clear()


func after_each() -> void:
	_rm()
	SaveManager.save_path = _orig
	SaveManager.load_save()


func _rm() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _open(stage_id: String) -> Node2D:
	GameState.current_stage_id = stage_id
	var b: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	return b


func test_entries_per_stage() -> void:
	var tut := str(DataDB.tutorial.get("stage", ""))
	var ids := func(stage_id: String) -> Array:
		return IntroCard.entries_for(stage_id, DataDB.get_stage(stage_id), DataDB.all, tut).map(func(e): return e["id"])
	assert_eq(ids.call("stage_01"), [], "1스테이지는 튜토리얼이 맡음")
	assert_eq(ids.call("stage_02"), ["jangseung"])
	assert_eq(ids.call("stage_03"), ["honbul"])
	assert_eq(ids.call("stage_04"), ["cheongsachorong"])
	assert_eq(ids.call("stage_05"), ["water_ghost"])
	assert_eq(ids.call("stage_06"), ["dokkaebi"])
	assert_eq(ids.call("stage_07"), [], "새것 없는 마당")
	assert_true(ids.call("stage_10").has("geuseundae"), "보스 소개")
	assert_false(ids.call("stage_10").has("shadow_small"), "분열로만 나오는 잡귀는 미리 안 알려 줌")


func test_shows_pauses_and_closes_once() -> void:
	var b: Node2D = await _open("stage_03")
	assert_not_null(b.intro, "새 잡귀가 있는 마당에 처음 들어가면 소개")
	var t0: float = b.sim.time_sec
	await wait_seconds(0.4)
	assert_eq(b.sim.time_sec, t0, "읽는 동안 판이 안 흐름")
	var ok: Button = null
	for c in b.intro.find_children("*", "Button", true, false):
		if c.text == Lang.t("알겠어요"):
			ok = c
	assert_not_null(ok)
	ok.pressed.emit()
	await wait_seconds(0.3)
	assert_null(b.intro, "닫힘")
	assert_gt(b.sim.time_sec, t0, "닫으면 판이 흐름")
	assert_true(SaveManager.has_seen_intro("honbul"), "본 것으로 저장")
	var b2: Node2D = await _open("stage_03")
	assert_null(b2.intro, "다시 들어가면 안 나옴")


func test_text_fits_panel_and_screen() -> void:
	for stage_id in ["stage_02", "stage_03", "stage_04", "stage_05", "stage_06", "stage_10"]:
		var b: Node2D = await _open(stage_id)
		var p: Panel = b.intro.panel
		var vp: Vector2 = b.lay.viewport_size
		assert_true(Rect2(Vector2.ZERO, vp).encloses(Rect2(p.position, p.size)), "%s 소개 창이 화면 안" % stage_id)
		for c in p.get_children():
			if c is Label:
				assert_lte(c.position.x + c.get_minimum_size().x, p.size.x, "%s 글자 옆으로 안 넘침: %s" % [stage_id, c.text])
				assert_lte(c.position.y + c.get_minimum_size().y, p.size.y, "%s 글자 아래로 안 넘침" % stage_id)
		b.queue_free()
		await wait_process_frames(1)
