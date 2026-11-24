extends GutTest
## QA: tutorial_guides_first_play — 1스테이지를 처음 하면 안내가 나오고, 행동(배치·줍기)으로 넘어가며,
## 끝내거나 건너뛰면 다시 안 나온다. 안내는 판 결과를 바꾸지 않는다(sim을 멈추지 않음).

const TEST_SAVE := "user://test_tutorial_save.json"
var _orig_path := ""
var battle: Node2D


func before_each() -> void:
	_orig_path = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_remove_save()
	SaveManager.load_save()
	GameState.clear()


func after_each() -> void:
	_remove_save()
	SaveManager.save_path = _orig_path
	SaveManager.load_save()


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _open_battle(stage_id: String = "stage_01") -> void:
	GameState.current_stage_id = stage_id
	battle = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)


## 단계 순서: 부적 걸개 놓기 → 줍기 → 해태 놓기 → 잠깐 칭찬 후 끝.
func _collect_one(sim: BattleSim) -> void:
	sim.spawn_drop(BattleSim.DropKind.PRODUCED, 25, 1, 4.5)
	assert_true(sim.collect_drop(sim.drops.back().uid))


func test_first_play_shows_tutorial_and_steps_follow_actions() -> void:
	await _open_battle()
	var tut: TutorialView = battle.tutorial
	assert_not_null(tut, "1스테이지 첫 판엔 안내가 나옴")
	var steps: Array = DataDB.tutorial["steps"]
	assert_eq(tut.current_text(), steps[0]["text"])
	var sim: BattleSim = battle.sim
	assert_true(sim.place("talisman_stand", 0, 0))
	assert_eq(tut.step, 1, "부적 걸개 놓기 → 다음")
	_collect_one(sim)
	assert_eq(tut.step, 2, "줍기 → 다음")
	assert_true(sim.place("haetae", 2, 1))
	assert_eq(tut.step, 3, "해태 놓기 → 잡귀 기다리기")
	# 액막이 연습: 안내 중엔 하나 더 있음
	var charges := int(sim.balance["amakki"]["charges"])
	assert_eq(sim.amakki_left, charges + int(DataDB.tutorial["bonus_amakki"]), "연습용 액막이")
	var sp := SimFactory.put_spirit(sim, "egg_ghost", 3, 6.0)
	sim.spirit_spawned.emit(sp)
	assert_eq(tut.step, 4, "첫 잡귀가 나오면 → 액막이 써 보기")
	await wait_process_frames(2)
	assert_eq(tut._frame_card, UiStyle.AMAKKI_TOOL, "액막이 버튼을 강조")
	assert_true(tut._card_frame.visible)
	assert_true(tut._lane_band.visible, "잡귀가 있는 줄을 강조")
	assert_almost_eq(tut._lane_band.position.y, battle.lay.cell_rect(3, 0).position.y, 0.5, "그 잡귀의 줄")
	assert_true(sim.use_amakki(3))
	assert_eq(tut.step, 5, "액막이를 쓰면 → 마무리")
	assert_false(sp.alive, "그 줄 잡귀가 쓸려 나감")
	assert_eq(sim.amakki_left, charges, "연습으로 써도 이 판의 액막이는 그대로 남음")
	assert_eq(sim.amakki_used_count(), 0, "'액막이 없이' 별도 그대로")
	await wait_seconds(float(steps[5]["sec"]) + 0.3)
	assert_false(is_instance_valid(tut), "마무리 뒤 안내가 사라짐")
	assert_true(SaveManager.is_tutorial_done(), "끝까지 보면 저장")
	assert_eq(sim.amakki_left, charges)


## 연습용 액막이는 안내가 끝나면(건너뛰기 포함) 거둔다 — 안 쓰고 건너뛰어도 두 번 쓸 수는 없음.
func test_bonus_amakki_is_taken_back_when_tutorial_ends() -> void:
	await _open_battle()
	var sim: BattleSim = battle.sim
	var charges := int(sim.balance["amakki"]["charges"])
	assert_eq(sim.amakki_left, charges + int(DataDB.tutorial["bonus_amakki"]))
	battle.tutorial.skip()
	await wait_process_frames(1)
	assert_eq(sim.amakki_left, charges, "건너뛰면 연습용은 사라짐")
	# 안내가 없는 판(다른 스테이지·이미 본 뒤)엔 처음부터 없음
	GameState.current_stage_id = "stage_02"
	var b2: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b2)
	await wait_process_frames(2)
	assert_eq(b2.sim.amakki_left, charges)


func test_actions_done_out_of_order_are_remembered() -> void:
	await _open_battle()
	var tut: TutorialView = battle.tutorial
	var sim: BattleSim = battle.sim
	assert_true(sim.place("haetae", 2, 1))         # 3단계 행동을 먼저
	_collect_one(sim)                               # 2단계 행동도 먼저
	assert_eq(tut.step, 0, "1단계는 아직")
	assert_true(sim.place("talisman_stand", 0, 0))
	assert_eq(tut.step, 3, "이미 한 2·3단계는 바로 넘어감")


func test_skip_hides_and_never_shows_again() -> void:
	await _open_battle()
	var tut: TutorialView = battle.tutorial
	tut._skip.pressed.emit()
	await wait_process_frames(1)
	assert_false(is_instance_valid(tut), "건너뛰기 → 사라짐")
	assert_true(SaveManager.is_tutorial_done())
	battle.queue_free()
	await _open_battle()
	assert_null(battle.tutorial, "다시 들어와도 안 나옴")


func test_not_shown_after_clearing_or_on_other_stages() -> void:
	SaveManager.mark_cleared("stage_01")
	await _open_battle()
	assert_null(battle.tutorial, "1스테이지를 깼으면 안 나옴")
	battle.queue_free()
	SaveManager.load_save()
	_remove_save()
	SaveManager.load_save()
	await _open_battle("stage_02")
	assert_null(battle.tutorial, "다른 스테이지엔 안 나옴")


func test_does_not_block_taps_on_grid() -> void:
	# 앞 테스트가 진짜 장면을 판으로 바꿔 두면 그 판이 혼자 지고 결과 창이 탭을 막음(2026-11-24 test_loadout에서 있었음)
	assert_ne(str(get_tree().current_scene.scene_file_path if get_tree().current_scene else ""), GameState.BATTLE_SCENE, "뒤에서 혼자 도는 판 없음")
	await _open_battle()
	var sim: BattleSim = battle.sim
	# 말풍선은 맨 윗줄 위에 겹친다 — 그 아래 칸도 눌려야 함
	var cell: Vector2 = battle.lay.cell_rect(0, 4).get_center()
	battle._select("talisman_stand")
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = get_viewport().get_final_transform() * cell
	e.global_position = e.position
	get_viewport().push_input(e)
	await wait_process_frames(1)
	assert_not_null(sim.guardian_at(0, 4), "안내 밑의 칸에도 놓임")


func test_every_step_text_fits_bubble_and_screen() -> void:
	await _open_battle()
	var tut: TutorialView = battle.tutorial
	for i in DataDB.tutorial["steps"].size():
		tut._go(i)
		var bottom: float = tut._text.position.y + tut._text.size.y
		assert_lte(bottom, tut._bubble.size.y, "%d단계 글자가 말풍선 안" % i)
		assert_lte(tut._text.position.x + tut._text.get_minimum_size().x, tut._bubble.size.x, "%d단계 글자가 옆으로 안 넘침" % i)
		assert_lte(tut._skip.position.y + tut._skip.size.y, battle.lay.grid_rect().end.y, "건너뛰기 버튼이 화면 안")
		if not is_instance_valid(tut):
			break


func test_battle_end_removes_tutorial_without_marking_done() -> void:
	await _open_battle()
	var tut: TutorialView = battle.tutorial
	battle.sim.battle_ended.emit(false, 2)
	await wait_process_frames(1)
	assert_false(is_instance_valid(tut))
	assert_false(SaveManager.is_tutorial_done(), "안 끝낸 안내는 다음 판에 다시")


## QA: lesson_wall_on_stage_two — 2판을 처음 하면 장승 소개를 닫은 뒤 짧은 안내가 나오고(잡귀를 기다림 → 그 잡귀의 줄에
## 장승 놓기 → 마무리), 끝내거나 건너뛰면 다시 안 나오며, 지킨 판엔 안 나오고, 연습용 액막이는 없다.
## (2026-11-17 사용자: "진행해줘" — 벽 없이 공격수부터 놓으면 2판부터 지는데 소개 한 줄뿐이었음)
func _lesson() -> Dictionary:
	return DataDB.tutorial["lessons"][0]


func _open_lesson_stage() -> TutorialView:
	SaveManager.data["tutorial_done"] = true
	SaveManager.data["cleared_stages"] = ["stage_01"]
	await _open_battle(_lesson()["stage"])
	assert_null(battle.tutorial, "소개를 읽는 동안엔 안내가 안 나옴(소개 창 뒤에 깔리지 않게)")
	assert_not_null(battle.intro, "새 수호물 장승 소개가 먼저")
	battle.intro.close()
	await wait_process_frames(2)
	return battle.tutorial


func test_lesson_follows_actions_and_is_saved() -> void:
	var tut := await _open_lesson_stage()
	assert_not_null(tut, "소개를 닫으면 짧은 안내")
	var steps: Array = _lesson()["steps"]
	assert_eq(tut.current_text(), steps[0]["text"])
	var sim: BattleSim = battle.sim
	assert_eq(sim.amakki_left, int(sim.balance["amakki"]["charges"]), "연습용 액막이는 1판 튜토리얼만")
	var sp := SimFactory.put_spirit(sim, "egg_ghost", 1, 7.0)
	sim.spirit_spawned.emit(sp)
	assert_eq(tut.step, 1, "잡귀가 나오면 → 장승 세우기")
	await wait_process_frames(2)
	assert_eq(tut._frame_card, "jangseung", "장승 카드를 강조")
	assert_true(tut._lane_band.visible, "잡귀의 줄을 강조")
	assert_almost_eq(tut._lane_band.position.y, battle.lay.cell_rect(1, 0).position.y, 0.5)
	assert_true(sim.place("jangseung", 1, 5))
	assert_eq(tut.step, 2, "장승을 놓으면 → 마무리")
	await wait_seconds(float(steps[2]["sec"]) + 0.3)
	assert_false(is_instance_valid(tut), "마무리 뒤 사라짐")
	assert_true(SaveManager.is_lesson_done(_lesson()["id"]), "끝까지 보면 저장")
	assert_true(SaveManager.is_tutorial_done(), "1판 튜토리얼 기록은 그대로")
	SaveManager.load_save()
	assert_true(SaveManager.is_lesson_done(_lesson()["id"]), "다시 읽어도 남음")


func test_lesson_skip_and_not_shown_again_or_after_clear() -> void:
	var tut := await _open_lesson_stage()
	tut.skip()
	await wait_process_frames(1)
	assert_true(SaveManager.is_lesson_done(_lesson()["id"]), "건너뛰면 끝난 것으로")
	var cfg := TutorialView.lesson_for(_lesson()["stage"], DataDB.tutorial)
	assert_true(cfg.is_empty(), "다시 안 나옴")
	# 안 본 채로 판을 지켰으면 지킨 판엔 안 나옴
	SaveManager.data["lessons_done"] = []
	SaveManager.data["cleared_stages"] = ["stage_01", _lesson()["stage"]]
	assert_true(TutorialView.lesson_for(_lesson()["stage"], DataDB.tutorial).is_empty(), "지킨 판엔 안 나옴")
	# 다른 판엔 없음
	SaveManager.data["cleared_stages"] = []
	assert_true(TutorialView.lesson_for("stage_03", DataDB.tutorial).is_empty())


func test_lesson_texts_fit_bubble() -> void:
	var tut := await _open_lesson_stage()
	for i in _lesson()["steps"].size():
		tut._go(i)
		if not is_instance_valid(tut):
			break
		assert_lte(tut._text.position.y + tut._text.size.y, tut._bubble.size.y, "%d단계 글자가 말풍선 안" % i)
		assert_lte(tut._text.position.x + tut._text.get_minimum_size().x, tut._bubble.size.x, "%d단계 옆으로 안 넘침" % i)


func test_old_save_without_lessons_field_is_fine() -> void:
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "cleared_stages": ["stage_01"], "tutorial_done": true}))
	f.close()
	SaveManager.load_save()
	assert_false(SaveManager.is_lesson_done("wall"))
	SaveManager.mark_lesson_done("wall")
	assert_true(SaveManager.is_lesson_done("wall"))
