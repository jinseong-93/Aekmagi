extends GutTest
## QA: loadout_picks_cards — 카드가 loadout_max보다 많은 판은 출진 준비에서 고른다. 추천은 부적 걸개·해태·이 판 잡귀를 푸는 카드를 넣고,
## 고른 카드만 판에 나오며, 카드바는 가장 많이 들고 갔을 때도 진행 글자·버튼과 겹치지 않는다. 봇도 추천 카드로 한다.

const TEST_SAVE := "user://test_loadout_save.json"
var _orig := ""


func before_each() -> void:
	_orig = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	SaveManager.load_save()
	SaveManager.data["tutorial_done"] = true
	for e in ["dueoksini", "yagwanggwi", "bulgasari", "imugi", "honbul", "water_ghost", "geuseundae", "eomnamu", "chae", "salt_jar", "jangseung", "cheongsachorong", "dokkaebi"]:
		SaveManager.data["seen_intros"].append(e)   # 소개 카드 없이
	GameState.clear()


func after_each() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	SaveManager.save_path = _orig
	SaveManager.load_save()
	GameState.clear()


func _rec(id: String) -> Array:
	return DataLoader.recommend_loadout(DataDB.get_stage(id), DataDB.guardians, DataDB.spirits, int(DataDB.balance["loadout_max"]))


func test_recommend_rules() -> void:
	var mx := int(DataDB.balance["loadout_max"])
	for id in DataDB.stage_order:
		var r := _rec(id)
		assert_lte(r.size(), mx, "%s 카드 %d장 이하" % [id, mx])
		assert_true(r.has("talisman_stand") and r.has("haetae"), "%s 걸개·해태" % id)
	assert_eq(_rec("stage_05"), DataDB.get_stage("stage_05")["cards"], "카드가 적은 판은 전부")
	assert_true(_rec("stage_13").has("eomnamu"), "두억시니 판엔 엄나무")
	assert_true(_rec("stage_15").has("chae"), "야광귀 판엔 체")
	assert_true(_rec("stage_17").has("salt_jar"), "불가사리 판엔 소금 단지")


func test_screen_toggle_limit_and_start() -> void:
	GameState.current_stage_id = "stage_17"
	var s: Control = load("res://scenes/loadout.tscn").instantiate()
	add_child_autofree(s)
	await wait_process_frames(2)
	var mx := int(DataDB.balance["loadout_max"])
	assert_eq(s.chosen.size(), mx, "추천으로 꽉 찬 채 시작")
	var outside: String = ""
	for c in DataDB.get_stage("stage_17")["cards"]:
		if not s.chosen.has(c):
			outside = c
	s.toggle(outside)
	assert_false(s.chosen.has(outside), "꽉 차면 더 못 넣음")
	s.toggle(s.chosen[0])
	assert_eq(s.chosen.size(), mx - 1, "빼기")
	s.toggle(outside)
	assert_true(s.chosen.has(outside), "빈자리에 넣기")
	for id in s.tiles:
		for l in s.tiles[id].find_children("*", "Label", true, false):
			assert_lte(l.get_minimum_size().x, s.TILE.x, "%s 카드 글자가 안 넘침" % id)
	var r: Rect2 = s.go_button.get_global_rect()
	for id in s.tiles:
		assert_false(s.tiles[id].get_global_rect().intersects(r), "출진 버튼과 카드가 안 겹침")
	# 진짜로 장면을 바꾸면 GUT 화면 뒤에 17판이 혼자 돌다가 져서 결과 창이 다음 테스트의 탭을 막음(2026-11-24) — 경로만 받음
	var went := []
	SceneFader.change_fn = func(path: String): went.append(path)
	s.start()
	assert_eq(Array(GameState.selected_cards).size(), mx)
	assert_true(Array(GameState.selected_cards).has(outside), "고른 카드로 출진")
	await wait_seconds(0.6)
	SceneFader.change_fn = SceneFader._change_scene
	assert_eq(went, [GameState.BATTLE_SCENE], "출진 → 전투")


func test_battle_uses_chosen_cards_and_bar_fits() -> void:
	var cards: Array = _rec("stage_20")
	GameState.start_stage("stage_20", PackedStringArray(cards))
	var b: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	assert_eq(b.sim.card_cooldowns.keys().size(), cards.size(), "고른 카드만")
	var hud: Hud = b.hud
	var label_r: Rect2 = hud._progress_label.get_global_rect()
	for c in hud.find_children("*", "CardView", true, false):
		assert_false(c.get_global_rect().intersects(label_r), "%s가 진행 글자와 겹침" % c.card_id)
		assert_false(c.get_global_rect().intersects(hud.fast_button.get_global_rect()), "%s가 빨리 감기와 겹침" % c.card_id)


func test_stage_select_routes_to_loadout() -> void:
	for i in 16:
		SaveManager.mark_cleared(DataDB.stage_order[i])
	var sel: Control = load("res://scenes/stage_select.tscn").instantiate()
	add_child_autofree(sel)
	await wait_seconds(0.5)
	var went := []
	SceneFader.change_fn = func(path: String): went.append(path)
	sel._start("stage_17")
	await wait_seconds(0.6)
	SceneFader.change_fn = SceneFader._change_scene
	assert_eq(went, ["res://scenes/loadout.tscn"], "카드가 많은 판은 출진 준비로")
	assert_eq(GameState.current_stage_id, "stage_17")


## 출진 준비 카드는 카드바 카드와 같은 나무 틀 + 진한 바탕이고, 고른 카드만 금빛 테두리가 맨 위에 보인다.
## 틀 그림이 없으면 예전 한지색 상자. (2026-11-10 "남은 곳도 하나씩 맞춰줘" ③)
func _open_loadout(stage_id: String = "stage_17") -> Control:
	GameState.current_stage_id = stage_id
	var s: Control = load("res://scenes/loadout.tscn").instantiate()
	add_child_autofree(s)
	await wait_process_frames(1)
	return s


func test_tiles_use_card_frame_and_gold_on_chosen() -> void:
	var s := await _open_loadout()
	for id in s.tiles:
		var b: Button = s.tiles[id]
		assert_true(b.get_theme_stylebox("normal") is StyleBoxTexture, "%s 나무 틀" % id)
		assert_eq(s.sels[id].visible, s.chosen.has(id), "%s 금빛 테두리는 고른 카드만" % id)
		assert_eq(s.sels[id].get_index(), b.get_child_count() - 1, "테두리는 그림·글자 위")
		assert_eq(s.sels[id].mouse_filter, Control.MOUSE_FILTER_IGNORE, "테두리가 탭을 막지 않음")
		assert_eq(s.fills[id].get_index(), 0, "진한 바탕은 맨 뒤")
	var first: String = s.chosen[0]
	s.toggle(first)
	assert_false(s.sels[first].visible, "빼면 테두리 사라짐")
	assert_lt(s.tiles[first].modulate.r, 1.0, "안 고른 카드는 어둡게")


func test_tiles_fallback_without_frame() -> void:
	var skin: Dictionary = DataDB.layout["card_skin"]
	var saved: String = skin["texture"]
	skin["texture"] = "res://assets/ui/__none__.png"
	var s := await _open_loadout()
	skin["texture"] = saved
	assert_true(s.sels.is_empty())
	for id in s.tiles:
		assert_true(s.tiles[id].get_theme_stylebox("normal") is StyleBoxFlat, "그림이 없으면 단색 상자(아트 규칙)")


## QA: loadout_info_panel — 출진 준비 아래 설명 창: 누른 카드의 이름·수치·설명과 이 판에서 그 카드가 잘 듣는 잡귀를 보여 주고,
## 글·그림은 창 안, 창은 카드·버튼과 안 겹치며 탭을 막지 않는다. 카드 오른쪽 위에도 잘 듣는 잡귀가 작게 보인다.
## (2026-11-11 사용자: "마당 고르기랑 출진 준비 아래쪽 채우기")
func test_info_panel_follows_tapped_card() -> void:
	var s := await _open_loadout()
	assert_false(s.counters_in_stage(s.info_id).is_empty(), "처음엔 이 판 잡귀를 푸는 카드의 설명")
	for id in s.tiles:
		s.toggle(id)
		await wait_process_frames(1)
		assert_eq(s.info_id, id, "누른 카드로 바뀜")
		var texts := []
		for l in s.info_panel.find_children("*", "Label", true, false):
			texts.append(l.text)
			var r := Rect2(l.position, l.get_minimum_size())
			assert_true(Rect2(Vector2.ZERO, s.info_panel.size).encloses(r), "%s: '%s' 창 안" % [id, l.text])
		assert_has(texts, DataDB.guardians[id]["name"])
		var hits: Array = s.counters_in_stage(id)
		for sid in hits:
			assert_has(texts, DataDB.spirits[sid]["name"], "%s가 잘 듣는 %s" % [id, sid])
		assert_eq(texts.has(Lang.t("이 판에서 잘 듣는 잡귀")), not hits.is_empty())
	var pr: Rect2 = s.info_panel.get_global_rect()
	for id in s.tiles:
		assert_false(pr.intersects(s.tiles[id].get_global_rect()), "창이 카드와 안 겹침")
	assert_false(pr.intersects(s.go_button.get_global_rect()), "창이 출진 버튼과 안 겹침")
	assert_false(pr.intersects(s.count_label.get_global_rect()), "창이 '들고 갈 수호물' 글과 안 겹침")
	assert_eq(s.info_panel.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_no_new_orphans()


## 카드가 많은 판마다(판에 따라 잘 듣는 잡귀 칸이 생겨 글 폭이 달라짐) 모든 카드의 글이 창 안에 들어간다.
func test_info_text_fits_on_every_loadout_stage() -> void:
	for sid in DataDB.stage_order:
		if DataDB.get_stage(sid)["cards"].size() <= int(DataDB.balance["loadout_max"]):
			continue
		var s := await _open_loadout(sid)
		for id in s.tiles:
			s.show_info(id)
			for l in s.info_panel.find_children("*", "Label", true, false):
				var r := Rect2(l.position, l.get_minimum_size())
				assert_true(Rect2(Vector2.ZERO, s.info_panel.size).encloses(r), "%s %s: '%s' 창 안" % [sid, id, l.text])
		assert_false(s.info_panel.get_global_rect().intersects(s.go_button.get_global_rect()), "%s 창이 출진 버튼과 안 겹침" % sid)
		s.free()


func test_counters_come_from_data_and_this_stage_only() -> void:
	var s := await _open_loadout()
	assert_true(s.counters_in_stage("salt_jar").has("bulgasari"), "17판: 소금 단지 ↔ 불가사리")
	assert_true(s.counters_in_stage("talisman_stand").is_empty())
	for id in s.tiles:
		for sid in s.counters_in_stage(id):
			assert_true(s.stage_spirits.has(sid), "이 판에 안 나오는 잡귀는 안 보임")


## QA: loadout_tap_vs_info — 출진 준비 카드를 짧게 누르면 넣고 빼기, 길게 누르거나 마우스를 올리면 설명만 바뀌고
## 고른 카드는 그대로다. 안내 글은 버튼·설명 창과 안 겹친다. (2026-11-11 사용자: "출진 준비에서 설명 보기와 선택 나누기")
func _press(s: Control, id: String, hold_sec: float) -> void:
	var b: Button = s.tiles[id]
	b.button_down.emit()
	if hold_sec > 0.0:
		await wait_seconds(hold_sec)
	b.pressed.emit()
	b.button_up.emit()
	await wait_process_frames(2)


func test_long_press_shows_info_without_toggling() -> void:
	var s := await _open_loadout()
	var long_sec := float(DataDB.layout["loadout"]["longpress_sec"])
	var id: String = s.chosen[0]
	var other := ""
	for c in s.tiles:
		if c != id and c != s.info_id:
			other = c
	var before: Array = s.chosen.duplicate()
	await _press(s, other, long_sec + 0.2)
	assert_eq(s.info_id, other, "길게 누르면 그 카드 설명")
	assert_eq(s.chosen, before, "고른 카드는 그대로")
	# 길게 누른 뒤에도 다음 짧은 누름은 정상
	await _press(s, id, 0.0)
	assert_false(s.chosen.has(id), "짧게 누르면 빠짐")
	assert_eq(s.info_id, id, "짧게 눌러도 설명은 그 카드로")
	await _press(s, id, 0.0)
	assert_true(s.chosen.has(id), "다시 짧게 누르면 들어감")


func test_hover_shows_info_only_and_quick_taps_do_not_misfire() -> void:
	var s := await _open_loadout()
	var before: Array = s.chosen.duplicate()
	var id: String = s.tiles.keys()[-1]
	s.tiles[id].mouse_entered.emit()
	assert_eq(s.info_id, id, "마우스를 올리면 설명")
	assert_eq(s.chosen, before, "고른 카드는 그대로")
	# 짧게 눌렀다 뗀 뒤 길게-누름 시간이 지나도(늦게 끝난 타이머) 설명이 엉뚱하게 바뀌지 않음
	var a: String = s.chosen[0]
	await _press(s, a, 0.0)
	s.tiles[id].mouse_entered.emit()
	await wait_seconds(float(DataDB.layout["loadout"]["longpress_sec"]) + 0.2)
	assert_eq(s.info_id, id, "늦은 타이머가 설명을 되돌리지 않음")
	assert_false(s.chosen.has(a), "짧은 누름은 한 번만 적용")


func test_hint_is_visible_and_clear_of_other_ui() -> void:
	var s := await _open_loadout()
	var cfg: Dictionary = DataDB.layout["loadout"]
	assert_true([cfg["hint_touch"], cfg["hint_mouse"]].has(s.hint_label.text))
	var r := Rect2(s.hint_label.global_position, s.hint_label.get_minimum_size())
	assert_false(r.intersects(s.go_button.get_global_rect()), "출진 버튼과 안 겹침")
	assert_false(r.intersects(s.info_panel.get_global_rect()), "설명 창과 안 겹침")
	assert_false(r.intersects(Rect2(s.count_label.global_position, s.count_label.get_minimum_size())), "'들고 갈 수호물' 글과 안 겹침")
	for b in s.find_children("*", "Button", true, false):
		assert_false(r.intersects(b.get_global_rect()), "버튼 %s와 안 겹침" % b.text)
	assert_lte(r.end.y, s.get_viewport_rect().size.y, "화면 안")
