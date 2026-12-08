extends GutTest
## QA: resume_prompt_after_crash — 판에 들어가면 "하던 판"(스테이지·카드)이 저장되고, 판이 끝나거나 메뉴로 나가면 지워지며,
## 판 화면이 그냥 사라지면(앱 꺼짐·튕김) 남는다. 남아 있으면 첫 화면이 그 판을 다시 할지 묻고, "다시 하기"는 같은 카드로
## 그 판을 처음부터, "아니요"는 기록만 지운다. 기록이 없거나 열리지 않은 판이면 묻지 않는다.

const TEST_SAVE := "user://test_resume_save.json"
var _orig := ""


var went: Array = []


func before_each() -> void:
	went = []
	SceneFader.change_fn = func(path: String): went.append(path)   # GUT 화면은 그대로
	_orig = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_rm()
	SaveManager.load_save()
	SaveManager.data["tutorial_done"] = true
	SaveManager.data["seen_intros"] = DataDB.guardians.keys() + DataDB.spirits.keys()
	GameState.clear()


func after_each() -> void:
	await wait_seconds(0.8)   # 전환 막이 걷힐 때까지
	SceneFader.change_fn = SceneFader._change_scene
	get_tree().paused = false
	Engine.time_scale = 1.0
	_rm()
	SaveManager.save_path = _orig
	SaveManager.load_save()
	GameState.clear()


func _rm() -> void:
	for s in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(TEST_SAVE + s):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE + s))


func _battle(stage_id: String, cards: Array) -> Node:
	GameState.start_stage(stage_id, PackedStringArray(cards))
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	return b


func _menu() -> Control:
	var m: Control = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	return m


func _unlock_to(n: int) -> void:
	for i in range(n - 1):
		SaveManager.data["cleared_stages"].append(DataDB.stage_order[i])


func test_marker_set_and_survives_crash() -> void:
	_unlock_to(3)
	var b := _battle("stage_03", DataDB.get_stage("stage_03")["cards"])
	await wait_frames(2)
	var p := SaveManager.get_in_progress(DataDB.stage_order)
	assert_eq(p.get("stage"), "stage_03", "판에 들어가면 하던 판 기록")
	assert_eq(Array(p.get("cards")), Array(DataDB.get_stage("stage_03")["cards"]))
	SaveManager.load_save()   # 파일에도 있는지
	assert_eq(SaveManager.get_in_progress(DataDB.stage_order).get("stage"), "stage_03", "파일에 저장됨")
	b.free()   # 앱이 꺼짐·튕김 — 판이 끝나지 않고 사라짐
	SaveManager.load_save()
	assert_eq(SaveManager.get_in_progress(DataDB.stage_order).get("stage"), "stage_03", "꺼져도 남음")


func test_marker_cleared_on_end_and_leave() -> void:
	_unlock_to(2)
	var b := _battle("stage_02", DataDB.get_stage("stage_02")["cards"])
	await wait_frames(2)
	b._on_battle_ended(false, 0)
	assert_true(SaveManager.get_in_progress(DataDB.stage_order).is_empty(), "판이 끝나면 지움")
	b.free()
	b = _battle("stage_02", DataDB.get_stage("stage_02")["cards"])
	await wait_frames(2)
	assert_false(SaveManager.get_in_progress(DataDB.stage_order).is_empty())
	b._leave_to("res://scenes/stage_select.tscn")   # 멈춤 메뉴 → 마당 고르기
	assert_true(SaveManager.get_in_progress(DataDB.stage_order).is_empty(), "메뉴로 나가면 지움")
	b.free()
	await wait_seconds(0.8)
	assert_eq(went, ["res://scenes/stage_select.tscn"])


func test_menu_asks_and_resumes_same_cards() -> void:
	_unlock_to(12)
	var cards := ["talisman_stand", "haetae", "jangseung", "eomnamu"]
	SaveManager.set_in_progress("stage_12", cards)
	var m := _menu()
	await wait_frames(2)
	assert_not_null(m.resume_panel, "하던 판이 있으면 물음")
	var lbl: Label = m.resume_panel.text_label
	assert_true(lbl.text.contains("12판" if Lang.is_source() else "stage 12"), "그 판 번호가 들어감")
	assert_true(lbl.text.contains(str(DataDB.get_stage("stage_12")["name"]).split(". ")[1]), "그 판 이름이 들어감")
	var panel: Panel = m.resume_panel.panel
	for c in [lbl, m.resume_panel.yes_button, m.resume_panel.no_button]:
		var r := Rect2(c.position, c.size)
		assert_true(Rect2(Vector2.ZERO, panel.size).encloses(r), "창 안에 들어감")
	assert_lte(lbl.get_minimum_size().x, lbl.size.x + 1.0, "글이 칸을 넘치지 않음")
	m.resume_panel.yes_button.pressed.emit()
	await wait_seconds(0.8)
	assert_eq(went, [GameState.BATTLE_SCENE], "다시 하기 → 출진 준비 없이 바로 그 판")
	# 같은 카드로 바로 전투 — 출진 준비를 거치지 않음
	assert_eq(GameState.resume_stage("stage_12", cards), GameState.BATTLE_SCENE)
	assert_eq(GameState.current_stage_id, "stage_12")
	assert_eq(Array(GameState.selected_cards), cards)


func test_resume_with_stale_cards_goes_normal_way() -> void:
	_unlock_to(12)
	assert_eq(GameState.resume_stage("stage_12", ["no_such_card"]), GameState.begin_stage("stage_12"), "카드가 안 맞으면 평소 길")
	assert_eq(GameState.resume_stage("stage_02", []), GameState.begin_stage("stage_02"))


func test_no_clears_marker() -> void:
	_unlock_to(3)
	SaveManager.set_in_progress("stage_03", DataDB.get_stage("stage_03")["cards"])
	var m := _menu()
	await wait_frames(2)
	m.resume_panel.no_button.pressed.emit()
	await wait_frames(1)
	assert_true(SaveManager.get_in_progress(DataDB.stage_order).is_empty(), "아니요 → 기록 지움")
	assert_false(is_instance_valid(m.resume_panel) and m.resume_panel.is_inside_tree(), "창 닫힘")


func test_no_prompt_without_marker_or_locked() -> void:
	var m := _menu()
	await wait_frames(2)
	assert_null(m.resume_panel, "기록 없으면 안 물음")
	SaveManager.set_in_progress("stage_15", ["haetae"])   # 아직 열리지 않은 판
	var m2 := _menu()
	await wait_frames(2)
	assert_null(m2.resume_panel, "열리지 않은 판은 안 물음")
	SaveManager.data["in_progress"] = {"stage": "stage_99", "cards": []}
	assert_true(SaveManager.get_in_progress(DataDB.stage_order).is_empty(), "없는 판은 무시")
