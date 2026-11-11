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
	var em: int = int(DataDB.balance["amakki"]["charges"])
	assert_has(texts, "물리친 잡귀 17  ·  남은 액막이 %d / %d" % [em, em])
	_assert_inside(p, battle.lay.viewport_size)


func test_lose() -> void:
	battle.sim.amakki_left -= 1
	battle.hud.show_result(false, {"has_next": false, "unlocked_ids": []})
	await wait_seconds(1.4)
	var p: Panel = battle.hud.result_panel
	var texts := _texts(p)
	assert_has(texts, "뚫림", "지면 뚫림 도장")
	assert_has(texts, "다시 하기")
	assert_does_not_have(texts, "지킴")
	var em: int = int(DataDB.balance["amakki"]["charges"])
	assert_has(texts, "물리친 잡귀 0  ·  남은 액막이 %d / %d" % [em - 1, em])
	_assert_inside(p, battle.lay.viewport_size)


## 졌을 때 힌트 한 줄("왜 졌는지")이 창 안에 들어가고 버튼과 겹치지 않으며, 이기면 안 나온다.
func test_lose_shows_hint_inside_panel() -> void:
	var longest := ""
	for r in DataDB.balance["defeat_hints"]:
		var t: String = str(r["text"]).replace("{spirit}", "불가사리").replace("{guardian}", "엄나무 가지")
		if t.length() > longest.length():
			longest = t
	battle.hud.show_result(false, {"has_next": false, "unlocked_ids": [], "hint": longest})
	await wait_seconds(1.4)
	var p: Panel = battle.hud.result_panel
	var hint: Label = battle.hud.result_hint
	assert_not_null(hint, "힌트가 보임")
	_assert_inside(p, battle.lay.viewport_size)
	var pad := UiStyle.panel_pad()
	var text_size := UiStyle.FONT.get_multiline_string_size(hint.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.HINT_PX)
	assert_lte(text_size.x, p.size.x - pad * 2.0, "가장 긴 힌트도 단청 띠 안쪽")
	for b in p.find_children("*", "Button", true, false):
		assert_gte(b.position.y, hint.position.y + text_size.y, "힌트가 버튼과 안 겹침")
	# 어떤 힌트든 가장 긴 이름을 넣어도 한 줄(끝 낱말만 다음 줄로 떨어지지 않게 — 2026-11-11 화면 확인)
	var g_name := ""
	for id in DataDB.guardians:
		if str(DataDB.guardians[id]["name"]).length() > g_name.length():
			g_name = DataDB.guardians[id]["name"]
	var s_name := ""
	for id in DataDB.spirits:
		if str(DataDB.spirits[id]["name"]).length() > s_name.length():
			s_name = DataDB.spirits[id]["name"]
	for r in DataDB.balance["defeat_hints"]:
		var line: String = str(r["text"]).replace("{spirit}", s_name).replace("{guardian}", g_name)
		assert_lte(UiStyle.FONT.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, Hud.HINT_PX).x, p.size.x - pad * 2.0, "'%s' 한 줄에 들어감" % line)


func test_win_has_no_hint() -> void:
	battle.hud.show_result(true, {"has_next": true, "unlocked_ids": [], "hint": "나오면 안 되는 글"})
	await wait_seconds(1.0)
	assert_null(battle.hud.result_hint)
	assert_does_not_have(_texts(battle.hud.result_panel), "나오면 안 되는 글")
