extends GutTest
## 결과 패널: 이기면 "지킴" 도장·다음 마당, 지면 "뚫림" 도장·다시 하기. 물리친 잡귀·남은 비상 부적 수가 맞고,
## 새 수호물은 그림+이름. 글자·버튼은 패널 안, 패널·도장은 화면 안.

var battle: Node2D


func before_each() -> void:
	GameState.clear()
	SaveManager.data["tutorial_done"] = true
	battle = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)


func after_each() -> void:
	SaveManager.load_save()


func _texts(n: Node) -> Array:
	var out := []
	for l in n.find_children("*", "Label", true, false):
		out.append(l.text)
	for b in n.find_children("*", "Button", true, false):
		out.append(b.text)
	return out


func _assert_inside(panel: Panel, vp: Vector2) -> void:
	for c in panel.get_children():
		if not c is Control or c.name == "Stamp":
			continue   # 도장은 일부러 모서리에 걸침
		if c is Label:
			var fits_own_box: bool = c.get_minimum_size().x <= c.size.x + 0.5
			assert_true(fits_own_box or c.position.x + c.get_minimum_size().x <= panel.size.x, "'%s' 옆으로 넘침" % c.text)
		assert_lte(c.position.x + c.size.x, panel.size.x + 0.5, "%s 오른쪽으로 넘침" % c.name)
		assert_lte(c.position.y + c.size.y, panel.size.y + 0.5, "%s 아래로 넘침" % c.name)
	assert_gte(panel.position.x, 0.0)
	assert_lte(panel.position.x + panel.size.x, vp.x)
	# 버튼이 글자를 덮지 않음(2026-11-08 새 수호물 이름과 버튼이 붙었음)
	for bt in panel.get_children():
		if bt is Button:
			for l in panel.get_children():
				if l is Label:
					var lr := Rect2(l.position, Vector2(l.size.x, l.get_minimum_size().y))
					assert_false(Rect2(bt.position, bt.size).intersects(lr), "'%s' 버튼이 '%s' 글자와 겹침" % [bt.text, l.text])
	var stamp: Control = panel.get_node("Stamp")
	assert_gte(panel.position.y + stamp.position.y, 0.0, "도장이 화면 위로 안 나감")
	assert_lte(panel.position.x + stamp.position.x + stamp.size.x, vp.x, "도장이 화면 오른쪽 안")


func test_win_with_unlock() -> void:
	battle.sim.spirits_defeated = 17
	battle.hud.show_result(true, {"has_next": true, "unlocked_ids": ["jangseung"]})
	await wait_seconds(1.2)
	var p: Panel = battle.hud.result_panel
	var texts := _texts(p)
	assert_has(texts, "지킴", "이기면 지킴 도장")
	assert_has(texts, "다음 마당")
	assert_has(texts, DataDB.guardians["jangseung"]["name"], "새 수호물 이름")
	assert_gt(p.find_children("*", "TextureRect", true, false).size(), 0, "새 수호물 그림")
	var em: int = battle.sim.rows * int(DataDB.balance["emergency_talisman_per_lane"])
	assert_has(texts, "물리친 잡귀 17  ·  남은 비상 부적 %d / %d" % [em, em])
	_assert_inside(p, battle.lay.viewport_size)


func test_lose() -> void:
	battle.sim.emergency_left[1] = 0
	battle.hud.show_result(false, {"has_next": false, "unlocked_ids": []})
	await wait_seconds(1.4)
	var p: Panel = battle.hud.result_panel
	var texts := _texts(p)
	assert_has(texts, "뚫림", "지면 뚫림 도장")
	assert_has(texts, "다시 하기")
	assert_does_not_have(texts, "지킴")
	var em: int = battle.sim.rows * int(DataDB.balance["emergency_talisman_per_lane"])
	assert_has(texts, "물리친 잡귀 0  ·  남은 비상 부적 %d / %d" % [em - 1, em])
	_assert_inside(p, battle.lay.viewport_size)
