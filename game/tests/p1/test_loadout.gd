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
	s.start()
	assert_eq(Array(GameState.selected_cards).size(), mx)
	assert_true(Array(GameState.selected_cards).has(outside), "고른 카드로 출진")
	await wait_seconds(0.6)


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
func _open_loadout() -> Control:
	GameState.current_stage_id = "stage_17"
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
