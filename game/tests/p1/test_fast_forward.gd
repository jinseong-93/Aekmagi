extends GutTest
## QA: fast_forward_doubles_speed — ▶▶ 버튼으로 빨리 감기를 켜면 판 시간이 data(fast_forward_scale)배로 흐르고,
## 다시 누르면 원래대로. 켠 상태는 다음 판에도 이어진다. 판 결과는 틱 수만 늘 뿐 같다(시뮬레이션은 그대로).

var battle: Node2D


func before_each() -> void:
	GameState.clear()
	GameState.fast_forward = false
	SaveManager.data["tutorial_done"] = true
	battle = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)
	battle.set_process(false)   # 시간을 직접 넣어 잼


func after_each() -> void:
	GameState.fast_forward = false
	SaveManager.load_save()


func _advance(real_sec: float) -> float:
	var t0: float = battle.sim.time_sec
	for i in int(real_sec * 60.0):
		battle._process(1.0 / 60.0)
	return battle.sim.time_sec - t0


func test_button_toggles_speed() -> void:
	var normal := _advance(1.0)
	battle.hud.fast_button.pressed.emit()
	assert_true(GameState.fast_forward, "▶▶ → 켜짐")
	var fast := _advance(1.0)
	assert_almost_eq(fast / normal, float(DataDB.balance["fast_forward_scale"]), 0.1, "판 시간이 배로 흐름")
	battle.hud.fast_button.pressed.emit()
	assert_false(GameState.fast_forward, "다시 누르면 꺼짐")
	assert_almost_eq(_advance(1.0), normal, 0.05)


func test_state_carries_to_next_battle_and_button_shows_it() -> void:
	battle.hud.fast_button.pressed.emit()
	var b2: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b2)
	await wait_process_frames(2)
	# 나무 틀 그림이 있으면 틀 안 바탕이, 없으면 버튼 상자가 금빛
	var lit: Control = b2.hud.fast_fill if b2.hud.fast_fill else b2.hud.fast_button
	var box: StyleBoxFlat = lit.get_theme_stylebox("panel" if b2.hud.fast_fill else "normal")
	assert_eq(box.bg_color, UiStyle.GOLD, "다음 판에도 켜진 모양")


func test_button_does_not_overlap_bar() -> void:
	var r: Rect2 = battle.hud.fast_button.get_global_rect()
	assert_false(r.intersects(battle.hud.menu_button.get_global_rect()), "메뉴 버튼과 안 겹침")
	assert_false(r.intersects(battle.hud._progress_label.get_global_rect()), "진행 글자와 안 겹침")
	for c in battle.hud.find_children("*", "CardView", true, false):
		assert_false(c.get_global_rect().intersects(battle.hud._progress_label.get_global_rect()), "%s 카드가 진행 글자와 안 겹침" % c.card_id)
