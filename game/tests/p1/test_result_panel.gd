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
	assert_has(texts, Lang.t("지킴"), "이기면 지킴 도장")
	assert_has(texts, Lang.t("다음 마당"))
	assert_has(texts, DataDB.guardians["jangseung"]["name"], "새 수호물 이름")
	assert_gt(p.find_children("*", "TextureRect", true, false).size(), 0, "새 수호물 그림")
	var em: int = int(DataDB.balance["amakki"]["charges"])
	assert_has(texts, Lang.t("물리친 잡귀 17  ·  남은 액막이 %d / %d") % [em, em])
	_assert_inside(p, battle.lay.viewport_size)


func test_lose() -> void:
	battle.sim.amakki_left -= 1
	battle.hud.show_result(false, {"has_next": false, "unlocked_ids": []})
	await wait_seconds(1.4)
	var p: Panel = battle.hud.result_panel
	var texts := _texts(p)
	assert_has(texts, Lang.t("뚫림"), "지면 뚫림 도장")
	assert_has(texts, Lang.t("다시 하기"))
	assert_does_not_have(texts, Lang.t("지킴"))
	var em: int = int(DataDB.balance["amakki"]["charges"])
	assert_has(texts, Lang.t("물리친 잡귀 0  ·  남은 액막이 %d / %d") % [em - 1, em])
	_assert_inside(p, battle.lay.viewport_size)


## 졌을 때 힌트 한 줄("왜 졌는지")이 창 안에 들어가고 버튼과 겹치지 않으며, 이기면 안 나온다.
func test_lose_shows_hint_inside_panel() -> void:
	var longest := ""
	for r in DataDB.balance["defeat_hints"]:
		var t: String = str(r["text"]).replace("{spirit}", Lang.t("불가사리")).replace("{guardian}", Lang.t("엄나무 가지"))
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
	battle.hud.show_result(true, {"has_next": true, "unlocked_ids": [], "hint": Lang.t("나오면 안 되는 글")})
	await wait_seconds(1.0)
	assert_null(battle.hud.result_hint)
	assert_does_not_have(_texts(battle.hud.result_panel), Lang.t("나오면 안 되는 글"))


## QA: result_marks_yard_and_game_end — 이긴 판이 그 마당의 마지막이면 "마당을 모두", 게임의 마지막이면 "모든 마당을"로
## 결과 창 글이 달라지고(마당 이름·모은 별이 들어감), 마지막 판은 하나 남은 버튼이 금빛이며, 글은 창 안에 들어간다.
## (2026-11-12 흐름 점검: 20판을 지켜도 다른 판과 똑같았고, 마당 2에서도 "해질녘 마당이 조용해졌다"로 나왔음)
func _labels(p: Panel) -> Array:
	var out := []
	for l in p.find_children("*", "Label", true, false):
		out.append(l.text)
	return out


func _find_button(p: Panel, text: String) -> Button:
	for b in p.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func test_normal_win_names_this_yard() -> void:
	battle.hud.show_result(true, {"has_next": true, "unlocked_ids": [], "yard_name": Lang.t("산속 서낭당")})
	await wait_seconds(1.0)
	var rt: Dictionary = DataDB.layout["result_text"]
	assert_eq(battle.hud.result_kind, "win")
	assert_has(_labels(battle.hud.result_panel), rt["win_title"])
	assert_has(_labels(battle.hud.result_panel), str(rt["win_sub"]).replace("{yard}", Lang.t("산속 서낭당")), "그 마당 이름으로")


func test_yard_done_and_all_done_texts() -> void:
	var rt: Dictionary = DataDB.layout["result_text"]
	battle.hud.show_result(true, {"has_next": true, "unlocked_ids": [], "yard_name": Lang.t("해질녘 마당"), "yard_done": true})
	await wait_seconds(1.0)
	assert_eq(battle.hud.result_kind, "yard_done")
	assert_has(_labels(battle.hud.result_panel), rt["yard_done_title"])
	assert_not_null(_find_button(battle.hud.result_panel, Lang.t("다음 마당")), "마당의 마지막 판이어도 다음 마당이 있으면 넘어갈 수 있음")
	_assert_inside(battle.hud.result_panel, battle.lay.viewport_size)
	var b2: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b2)
	await wait_process_frames(2)
	b2.hud.show_result(true, {"has_next": false, "unlocked_ids": [], "yard_name": Lang.t("산속 서낭당"), "yard_done": true, "all_done": true, "star_total": 60, "star_max": 60})
	await wait_seconds(1.0)
	assert_eq(b2.hud.result_kind, "all_done")
	var texts := _labels(b2.hud.result_panel)
	assert_has(texts, rt["all_done_title"])
	assert_has(texts, str(rt["all_done_sub"]).replace("{stars}", "60").replace("{max}", "60"), "모은 별이 들어감")
	assert_null(_find_button(b2.hud.result_panel, Lang.t("다음 마당")))
	# 마지막 판(2026-11-26): 금빛 "끝맺음" + 마당 고르기
	var only := _find_button(b2.hud.result_panel, DataDB.layout["ending"]["result_button"])
	assert_not_null(only, "끝맺음 버튼")
	assert_true(only.get_theme_stylebox("normal") is StyleBoxTexture, "끝맺음이 금빛 주요 버튼")
	assert_not_null(_find_button(b2.hud.result_panel, Lang.t("마당 고르기")), "마당 고르기도 있음")
	# 글자가 양 끝 구름 무늬(그림 폭의 margin_x_frac)에 닿지 않음
	var skin: StyleBoxTexture = only.get_theme_stylebox("normal")
	var text_w := UiStyle.FONT_TITLE.get_string_size(only.text, HORIZONTAL_ALIGNMENT_LEFT, -1, only.get_theme_font_size("font_size")).x
	assert_lte(text_w, only.size.x - skin.texture_margin_left - skin.texture_margin_right, "금빛 버튼 글자가 구름 무늬 사이에 들어감")
	# 판의 연결(진짜 장면을 끝맺음으로 바꿈 — 뒤 테스트의 탭을 막음)은 끊고 신호만 확인
	for c in b2.hud.ending_pressed.get_connections():
		b2.hud.ending_pressed.disconnect(c["callable"])
	var fired := [false]
	b2.hud.ending_pressed.connect(func(): fired[0] = true)
	only.pressed.emit()
	assert_true(fired[0], "끝맺음을 누르면 ending_pressed")
	_assert_inside(b2.hud.result_panel, b2.lay.viewport_size)
	for t in texts:
		assert_false(str(t).contains("{"), "'%s' 채울 자리가 남지 않음" % t)


func test_titles_fit_panel_width() -> void:
	var rt: Dictionary = DataDB.layout["result_text"]
	var w := 800.0 - UiStyle.panel_pad() * 2.0
	for k in ["win_title", "yard_done_title", "all_done_title", "lose_title"]:
		assert_lte(UiStyle.font_for(60).get_string_size(rt[k], HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x, w, "'%s' 제목이 단청 띠 안쪽" % rt[k])


func test_battle_tells_hud_which_end_it_is() -> void:
	# 실제 판 끝: 마당 1의 마지막 판 → yard_done, 게임의 마지막 판 → all_done, 그 밖엔 win
	var orig_path: String = SaveManager.save_path
	SaveManager.save_path = "user://test_result_end_save.json"   # 이기면 저장하므로 진짜 저장을 건드리지 않게
	SaveManager.load_save()
	var order: Array = DataDB.stage_order
	var last_of_first_yard := ""
	for i in order.size() - 1:
		if DataDB.get_stage(order[i]).get("yard", "folk") != DataDB.get_stage(order[i + 1]).get("yard", "folk"):
			last_of_first_yard = order[i]
			break
	for pair in [[order[1], "win"], [last_of_first_yard, "yard_done"], [order[-1], "all_done"]]:
		for id in DataDB.spirits.keys() + DataDB.guardians.keys():
			if not SaveManager.data["seen_intros"].has(id):
				SaveManager.data["seen_intros"].append(id)
		GameState.clear()
		GameState.begin_stage(pair[0])
		var b: Node2D = load("res://scenes/battle.tscn").instantiate()
		add_child_autofree(b)
		await wait_process_frames(2)
		b.sim._end(true, -1)
		await wait_process_frames(2)
		assert_eq(b.hud.result_kind, pair[1], "%s를 지킨 결과 창" % pair[0])
		b.free()
		Engine.time_scale = 1.0
	GameState.clear()
	if FileAccess.file_exists(SaveManager.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SaveManager.save_path))
	SaveManager.save_path = orig_path
	SaveManager.load_save()
