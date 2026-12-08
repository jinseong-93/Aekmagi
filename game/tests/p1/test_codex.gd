extends GutTest
## QA: codex_shows_met_only — 도감은 만난 수호물·잡귀만 그림·이름·설명·옛이야기를 보여 주고, 못 만난 것은 ???와 만날 마당.
## 잡귀는 판에서 한 번 나오면(판이 끝나거나 화면을 떠날 때) 저장된다. 모든 글은 창 안에 들어간다. 첫 화면에서 도감으로 간다.

const TEST_SAVE := "user://test_codex_save.json"
var _orig := ""


func before_each() -> void:
	_orig = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_rm()
	SaveManager.load_save()
	SaveManager.data["tutorial_done"] = true
	GameState.clear()


func after_each() -> void:
	_rm()
	SaveManager.save_path = _orig
	SaveManager.load_save()


func _rm() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _open() -> Control:
	var c: Control = load("res://scenes/codex.tscn").instantiate()
	add_child_autofree(c)
	await wait_process_frames(2)
	return c


func _labels(n: Node) -> Array:
	return n.find_children("*", "Label", true, false).map(func(l): return l.text)


func test_new_save_meets_only_starting_guardians() -> void:
	var c: Control = await _open()
	assert_true(c.is_met("talisman_stand") and c.is_met("haetae"), "처음 카드 둘은 만난 것")
	assert_false(c.is_met("jangseung"), "2스테이지에 못 가 봤으면 장승은 아직")
	assert_false(c.is_met("egg_ghost"), "판을 안 했으면 잡귀는 아직")
	assert_eq(c.tiles.size(), DataDB.guardians.size() + DataDB.spirits.size(), "모든 수호물·잡귀 칸")
	assert_true(_labels(c.tiles["jangseung"]).has("???"))
	c.select("jangseung")
	await wait_process_frames(1)
	var texts := " ".join(_labels(c.detail))
	assert_string_contains(texts, Lang.t("%d번째 마당") % int(DataDB.guardians["jangseung"]["unlock_stage"]), "만날 마당 알려 줌")
	assert_false(texts.contains(DataDB.guardians["jangseung"]["lore"]), "못 만난 것의 이야기는 숨김")


func test_battle_marks_met_spirits() -> void:
	var b: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	b.sim._spawn_spirit("egg_ghost", 2)
	b.free()
	assert_true(SaveManager.has_met_spirit("egg_ghost"), "판에서 나온 잡귀는 화면을 떠나도 저장")
	SaveManager.load_save()
	assert_true(SaveManager.has_met_spirit("egg_ghost"))


func test_every_entry_text_fits() -> void:
	SaveManager.data["met_spirits"] = DataDB.spirits.keys()
	for id in DataDB.stage_order:
		SaveManager.data["cleared_stages"].append(id)
	var c: Control = await _open()
	for id in c.tiles:
		c.select(id)
		await wait_process_frames(1)
		var texts := " ".join(_labels(c.detail))
		var def: Dictionary = DataDB.spirits[id] if DataDB.spirits.has(id) else DataDB.guardians[id]
		assert_true(texts.replace("\n", " ").contains(def["lore"].left(10)), "%s 옛이야기 보임" % id)
		assert_lte(c.content_bottom, c.detail.size.y - 20.0, "%s 글이 창 안" % id)
		for l in c.detail.find_children("*", "Label", true, false):
			assert_lte(l.position.x + l.get_minimum_size().x, c.detail.size.x, "%s 글자가 옆으로 안 넘침" % id)
			assert_false(l.text.contains("\n·"), "%s 줄 맨 앞에 ·가 매달리지 않음" % id)
	for id in c.tiles:
		for l in c.tiles[id].find_children("*", "Label", true, false):
			assert_lte(l.get_minimum_size().x, c.TILE.x, "%s 칸 이름이 안 넘침" % id)
	var r: Rect2 = c.detail.get_global_rect()
	for id in c.tiles:
		assert_false(c.tiles[id].get_global_rect().intersects(r), "칸이 설명 창과 안 겹침")


func test_main_menu_has_codex_button() -> void:
	var m: Control = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	await wait_process_frames(2)
	assert_not_null(m.codex_button)
	assert_false(m.codex_button.get_global_rect().intersects(m.settings_button.get_global_rect()), "설정과 안 겹침")
	assert_true(m.title.get_global_rect().end.y < m.codex_button.position.y or not m.codex_button.get_global_rect().intersects(m.title.get_global_rect()), "제목과 안 겹침")


## 마당 3(2026-11-26): 칸이 늘어도 모든 칸이 화면 안, 이름이 칸 안(줄임표 없이)
func test_all_tiles_inside_screen() -> void:
	var c: Control = load("res://scenes/codex.tscn").instantiate()
	add_child_autofree(c)
	await wait_process_frames(2)
	var vp := c.get_viewport_rect().size
	for id in c.tiles:
		var t: Control = c.tiles[id]
		assert_lte(t.position.y + t.size.y, vp.y, "%s 칸이 화면 아래로 안 나감" % id)
		assert_lte(t.position.x + t.size.x, c.detail.position.x, "%s 칸이 설명 창과 안 겹침" % id)
		var def: Dictionary = DataDB.spirits[id] if DataDB.spirits.has(id) else DataDB.guardians[id]
		var nm := UiStyle.label(def["name"], 18)
		assert_lte(nm.get_minimum_size().x, t.size.x, "%s 이름이 칸 안" % id)
		nm.free()
