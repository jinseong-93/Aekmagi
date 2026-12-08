extends GutTest
## QA: play_log_records_each_try — 판이 끝날 때마다(이김·짐·판 도중 다시 하기·메뉴로 나감) 한 줄씩 기록되고(한 판에 한 번),
## 몇 번째 도전·걸린 시간·진 줄과 잡귀·액막이 쓴 시각·처음 놓은 수호물이 들어가며, 판 도중 꺼진 판은 다음에 켤 때 "closed"로
## 한 번만 남고, 내보내기는 기록 전체를 클립보드에 복사한다. 판 결과와 무관. (2026-11-26 사용자: "플레이 기록 진행해줘")

const TEST_SAVE := "user://test_playlog_save.json"
const TEST_LOG := "user://test_play_log.jsonl"
var _orig_save := ""
var _orig_log := ""
var went: Array = []


func before_each() -> void:
	_orig_save = SaveManager.save_path
	_orig_log = PlayLog.log_path
	SaveManager.save_path = TEST_SAVE
	PlayLog.log_path = TEST_LOG
	_rm()
	SaveManager.load_save()
	SaveManager.data["tutorial_done"] = true
	SaveManager.data["seen_intros"] = DataDB.guardians.keys() + DataDB.spirits.keys()
	SaveManager.data["cleared_stages"] = ["stage_01"]
	went = []
	SceneFader.change_fn = func(path: String): went.append(path)
	GameState.clear()


func after_each() -> void:
	await wait_seconds(0.8)
	SceneFader.change_fn = SceneFader._change_scene
	get_tree().paused = false
	_rm()
	SaveManager.save_path = _orig_save
	PlayLog.log_path = _orig_log
	SaveManager.load_save()
	GameState.clear()


func _rm() -> void:
	for p in [TEST_SAVE, TEST_SAVE + ".bak", TEST_SAVE + ".tmp", TEST_LOG]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _battle(stage_id: String) -> Node:
	GameState.start_stage(stage_id, PackedStringArray(DataDB.get_stage(stage_id)["cards"]))
	var b: Node = load("res://scenes/battle.tscn").instantiate()
	add_child(b)
	return b


func test_win_and_lose_lines_with_details() -> void:
	var b := _battle("stage_02")
	await wait_process_frames(10)
	assert_true(b.sim.place("talisman_stand", 0, 0))
	b.sim.amakki_left = 1
	b.sim.use_amakki(3)
	b.sim._breach(2, "egg_ghost")
	await wait_process_frames(2)
	b.free()
	b = _battle("stage_02")
	await wait_process_frames(5)
	b.sim._end(true, -1)
	await wait_process_frames(2)
	b.free()
	var lines := PlayLog.read_lines()
	assert_eq(lines.size(), 2, "판마다 한 줄")
	var lose: Dictionary = lines[0]
	assert_eq(lose["result"], "lose")
	assert_eq(int(lose["try"]), 1)
	assert_eq(int(lose["breach_row"]), 2, "진 줄")
	assert_eq(lose["breach_by"], "egg_ghost", "넘은 잡귀")
	assert_eq(lose["amakki"].size(), 1, "액막이 쓴 시각")
	assert_eq(int(lose["amakki"][0][1]), 3, "액막이 쓴 줄")
	assert_eq(lose["first_placed"], ["talisman_stand"], "처음 놓은 수호물")
	assert_gt(float(lose["play_sec"]), 0.0, "걸린 시간")
	assert_eq(lines[1]["result"], "win")
	assert_eq(int(lines[1]["try"]), 2, "두 번째 도전")
	assert_eq(lines[1]["stars"].size(), DataDB.balance["stars"].size(), "이긴 판은 별")


func test_retry_and_quit_mid_battle_once() -> void:
	var b := _battle("stage_02")
	await wait_process_frames(5)
	b.hud.retry_pressed.emit()   # 판 도중 다시 하기
	b.hud.retry_pressed.emit()   # 두 번 눌러도 한 줄
	await wait_process_frames(2)
	b.free()
	b = _battle("stage_02")
	await wait_process_frames(5)
	b._leave_to("res://scenes/stage_select.tscn")
	await wait_process_frames(2)
	b.free()
	b = _battle("stage_02")
	await wait_process_frames(5)
	b.sim._end(true, -1)
	await wait_process_frames(2)
	b._leave_to("res://scenes/stage_select.tscn")   # 끝난 판에서 나가는 건 따로 안 남김
	await wait_process_frames(2)
	b.free()
	var results := PlayLog.read_lines().map(func(d): return d["result"])
	assert_eq(results, ["retry", "quit", "win"])


func test_closed_mid_battle_logged_once_on_next_launch() -> void:
	var b := _battle("stage_02")
	await wait_process_frames(5)
	b.free()   # 앱이 꺼짐(판이 끝나지 않고 사라짐)
	assert_eq(PlayLog.read_lines().size(), 0, "꺼질 땐 쓸 틈이 없음")
	SaveManager.load_save()   # 다시 켬
	PlayLog._log_closed_last_time()
	PlayLog._log_closed_last_time()   # 두 번 켜도 한 번만
	var lines := PlayLog.read_lines()
	assert_eq(lines.size(), 1)
	assert_eq(lines[0]["result"], "closed")
	assert_eq(lines[0]["stage"], "stage_02")
	assert_eq(int(lines[0]["try"]), 1)
	assert_false(SaveManager.get_in_progress(DataDB.stage_order).is_empty(), "이어 하기 창은 그대로 뜸")


func test_export_copies_all_lines() -> void:
	PlayLog.append({"stage": "stage_01", "result": "win"})
	PlayLog.append({"stage": "stage_02", "result": "lose"})
	assert_eq(PlayLog.export_to_clipboard(false), 2)
	var panel: Control = load("res://view/settings_panel.gd").new()
	add_child_autofree(panel)
	await wait_process_frames(1)
	panel.export_button.pressed.emit()
	assert_eq(panel.export_button.text, Lang.t("%d판 복사") % 2)
	assert_lte(panel.export_button.get_minimum_size().x, panel.export_button.size.x + 0.5, "글이 버튼 안")
