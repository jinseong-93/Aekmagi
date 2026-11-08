extends GutTest
## QA: scene_fade_blocks_and_completes — 화면 전환은 막이 덮인 뒤 장면을 한 번만 바꾸고, 전환 중엔 탭을 막으며,
## 끝나면 막이 사라져 탭이 다시 통한다. 멈춘 동안·느린 화면(승리 슬로모션)에서도 끝까지 간다.
## 장면 바꾸기는 모두 SceneFader를 거친다(직접 바꾸면 전환 없이 툭 바뀜).

var calls: Array = []


func before_each() -> void:
	calls.clear()
	SceneFader.change_fn = func(path: String): calls.append(path)   # GUT 화면은 그대로


func after_each() -> void:
	SceneFader.change_fn = SceneFader._change_scene
	get_tree().paused = false
	Engine.time_scale = 1.0


func _total_sec() -> float:
	var c: Dictionary = DataDB.layout["scene_fade"]
	return float(c["out_sec"]) + float(c["in_sec"])


func test_fades_changes_once_and_unblocks() -> void:
	SceneFader.go_to("res://scenes/main_menu.tscn")
	assert_true(SceneFader.busy)
	assert_eq(SceneFader.curtain.mouse_filter, Control.MOUSE_FILTER_STOP, "전환 중엔 탭을 막음")
	assert_eq(calls.size(), 0, "막이 덮이기 전엔 장면이 그대로")
	SceneFader.go_to("res://scenes/stage_select.tscn")   # 연타
	await wait_seconds(_total_sec() + 0.15)
	assert_eq(calls, ["res://scenes/main_menu.tscn"], "한 번만, 처음 누른 곳으로")
	assert_false(SceneFader.busy)
	assert_false(SceneFader.curtain.visible, "끝나면 막이 사라짐")
	assert_eq(SceneFader.curtain.mouse_filter, Control.MOUSE_FILTER_IGNORE, "탭이 다시 통함")


func test_completes_while_paused_and_unpauses_before_swap() -> void:
	get_tree().paused = true
	var paused_at_swap := []
	SceneFader.change_fn = func(path: String):
		calls.append(path)
		paused_at_swap.append(get_tree().paused)
	SceneFader.reload()
	# 멈춘 동안엔 GUT 타이머가 멈추므로 실제 시간으로 기다림
	var start := Time.get_ticks_msec()
	while SceneFader.busy and Time.get_ticks_msec() - start < 3000:
		await get_tree().process_frame
	assert_eq(calls, [""], "멈춘 동안에도 다시 불러오기까지 감")
	assert_eq(paused_at_swap, [false], "장면을 바꾸기 전에 멈춤이 풀림(안 풀리면 다음 화면이 얼어 버림)")


func test_completes_in_real_time_during_slowmo() -> void:
	Engine.time_scale = 0.2
	SceneFader.go_to("res://scenes/battle.tscn")
	var start := Time.get_ticks_msec()
	while SceneFader.busy and Time.get_ticks_msec() - start < 3000:
		await get_tree().process_frame
	var took := (Time.get_ticks_msec() - start) / 1000.0
	assert_eq(calls.size(), 1)
	assert_lt(took, _total_sec() + 0.5, "느린 화면이어도 전환은 실제 시간대로(%.2f초)" % took)


func test_curtain_draws_above_everything() -> void:
	SaveManager.data["tutorial_done"] = true
	var battle: Node = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)
	battle.open_menu()
	battle.hud.show_settings()   # 가장 위에 뜨는 창들까지
	var checked := 0
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		var scr: Script = n.get_script()
		if scr and scr.resource_path.begins_with("res://addons/gut"):
			continue   # GUT 자체 화면
		if n != SceneFader and not n.name.begins_with("Gut"):
			assert_lt(n.layer, SceneFader.layer, "%s가 전환 막 위에 그려짐" % n.name)
			checked += 1
	assert_gt(checked, 0, "판 화면의 층을 하나 이상 비교함")
	get_tree().paused = false
	SaveManager.load_save()


## 같은 실수 막기: 장면을 직접 바꾸는 곳이 없어야 함.
func test_no_direct_scene_change_outside_fader() -> void:
	for dir in ["res://scenes", "res://view", "res://core"]:
		for f in DirAccess.get_files_at(dir):
			if not f.ends_with(".gd"):
				continue
			var src := FileAccess.get_file_as_string(dir + "/" + f)
			assert_false(src.contains("change_scene_to") or src.contains("reload_current_scene"),
				"%s/%s가 장면을 직접 바꿈 — SceneFader.go_to / reload를 쓸 것" % [dir, f])
