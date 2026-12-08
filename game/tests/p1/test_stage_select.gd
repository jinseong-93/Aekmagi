extends GutTest
## 마당 고르기: 열린/잠긴/지킨 마당이 구별되고, 다음에 할 마당이 표시되며, 글자·그림이 카드 안에 들어가고,
## 배경은 워터마크 자리를 숨긴다. (저장은 테스트용 경로)

const TEST_SAVE := "user://test_select_save.json"
var _orig := ""
var screen: Control


func before_each() -> void:
	_orig = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	SaveManager.data = SaveManager.default_data()
	SaveManager.data["cleared_stages"] = ["stage_01", "stage_02"]
	screen = load("res://scenes/stage_select.tscn").instantiate()
	add_child_autofree(screen)
	await wait_seconds(0.8)


func after_each() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	SaveManager.save_path = _orig
	SaveManager.load_save()


func test_open_locked_cleared_next() -> void:
	assert_eq(screen.slots.size(), 10, "한 마당(탭)에 10칸")
	assert_eq(screen.current_yard, "folk", "다음 마당이 마당 1에 있으면 마당 1 탭")
	assert_true(screen.tabs["shrine"].disabled, "마당 1을 다 못 지키면 마당 2 탭은 잠김")
	assert_false(screen.slots["stage_01"].disabled, "1 열림")
	assert_false(screen.slots["stage_03"].disabled, "2를 지켰으니 3 열림")
	assert_true(screen.slots["stage_04"].disabled, "4는 잠김")
	assert_eq(screen.next_stage, "stage_03", "다음에 할 마당 = 3")
	var has_seal := func(b: Button) -> bool:
		for l in b.find_children("*", "Label", true, false):
			if l.text == Lang.t("지킴"):
				return true
		return false
	assert_true(has_seal.call(screen.slots["stage_01"]), "지킨 마당엔 도장")
	assert_false(has_seal.call(screen.slots["stage_03"]), "안 지킨 마당엔 도장 없음")


func test_contents_fit_inside_slots() -> void:
	for id in screen.slots:
		var b: Button = screen.slots[id]
		for c in b.get_children():
			if c is Control:
				var r := Rect2(c.position, c.size)
				if c is Label:
					r.size.x = maxf(r.size.x, c.get_minimum_size().x) if c.text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING else r.size.x
				assert_lte(r.end.x, b.size.x + 0.5, "%s: %s 오른쪽으로 넘침" % [id, c.name])
				assert_lte(r.end.y, b.size.y + 0.5, "%s: %s 아래로 넘침" % [id, c.name])


func test_open_slot_shows_spirit_pictures() -> void:
	var icons: Array = screen.slots["stage_03"].find_children("*", "TextureRect", true, false)
	assert_gt(icons.size(), 0, "나오는 잡귀가 그림으로")


func test_background_hides_watermark() -> void:
	var vp := screen.get_viewport_rect().size
	var usable := float(DataDB.layout["scene"]["bg_usable_width_frac"])
	var bg: TextureRect = screen.bg
	assert_lte(bg.position.x, 0.0)
	assert_gte(bg.position.x + bg.size.x * usable, vp.x - 0.5, "워터마크 자리는 화면 밖")


## 2026-11-09 마당 2: 탭으로 마당을 바꾸면 그 마당의 10칸(11~20)이 나오고, 마당 1을 다 지키면 마당 2 탭이 열린다.
func test_yard_tabs_switch() -> void:
	for i in 10:
		SaveManager.mark_cleared(DataDB.stage_order[i])
	var s2: Control = load("res://scenes/stage_select.tscn").instantiate()
	add_child_autofree(s2)
	await wait_seconds(0.5)
	assert_eq(s2.current_yard, "shrine", "다음에 할 마당(11)이 있는 탭으로 시작")
	assert_false(s2.tabs["shrine"].disabled)
	assert_true(s2.slots.has("stage_11") and s2.slots.has("stage_20"))
	assert_eq(s2.bg.texture.resource_path, BattleView.yard_bg_path(DataDB.layout["yards"]["shrine"]), "마당 2 배경")
	assert_false(s2.slots["stage_11"].disabled, "11 열림")
	s2.tabs["folk"].pressed.emit()
	await wait_process_frames(2)
	assert_true(s2.slots.has("stage_01") and not s2.slots.has("stage_11"), "마당 1 탭")
	for id in s2.slots:
		var r: Rect2 = s2.slots[id].get_global_rect()
		for t in s2.tabs.values():
			assert_false(r.intersects(t.get_global_rect()), "탭이 칸과 안 겹침")


## QA: slot_skin_frame — 마당 칸은 카드와 같은 나무 틀 + 틀 안 바탕이고, 내용(도장·이름·그림·별)은 틀 안쪽에 있으며,
## 다음에 할 마당만 금빛 테두리가 맨 위에 보이고, 긴 이름은 줄여서 잘리지 않게 넣는다. 틀 그림이 없으면 단색 상자.
## (2026-11-10 "남은 곳도 하나씩 맞춰줘" ④)
func _all_yards_screen() -> Control:
	for i in 16:
		SaveManager.mark_cleared(DataDB.stage_order[i])
	var s: Control = load("res://scenes/stage_select.tscn").instantiate()
	add_child_autofree(s)
	await wait_seconds(0.5)
	return s


func test_slots_use_card_frame_with_content_inside() -> void:
	var inner := UiStyle.wood_inner_px(UiStyle.skin_box("card_skin"))
	var vp := screen.get_viewport_rect().size
	for id in screen.slots:
		var b: Button = screen.slots[id]
		assert_true(b.get_theme_stylebox("normal") is StyleBoxTexture, "%s 나무 틀" % id)
		assert_true(b.get_theme_stylebox("disabled") is StyleBoxTexture, "%s 잠긴 칸도 틀" % id)
		assert_true(Rect2(Vector2.ZERO, vp).encloses(b.get_global_rect()), "%s 칸이 화면 안" % id)
		var box := Rect2(Vector2(inner, inner), b.size - Vector2(inner, inner) * 2.0)
		for c in b.find_children("*", "Control", true, false):
			if c.get_parent() == b or c.rotation != 0.0 or c.get_parent().rotation != 0.0:
				continue   # 칸의 직접 자식(틀 안 바탕·내용 상자·금빛 테두리)과 비스듬한 도장은 빼고
			var r := Rect2(c.global_position - b.global_position, c.size)
			assert_true(box.grow(0.5).encloses(r), "%s의 %s가 틀 안쪽" % [id, c.get_class()])
	var gold: Array = screen.slots["stage_03"].find_children("NextGold", "Panel", true, false)
	assert_eq(gold.size(), 1, "다음에 할 마당엔 금빛 테두리")
	assert_eq(gold[0].get_index(), screen.slots["stage_03"].get_child_count() - 1, "맨 위")
	assert_eq(gold[0].mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(screen.slots["stage_01"].find_children("NextGold", "Panel", true, false).size(), 0)


func test_long_stage_names_fit_without_ellipsis() -> void:
	var s := await _all_yards_screen()
	for yard in s.yard_ids:
		s.show_yard(yard)
		await wait_process_frames(2)
		for id in s.slots:
			var full: String = DataDB.get_stage(id).get("name", id)
			var short_name := full.get_slice(". ", 1) if full.contains(". ") else full
			for l in s.slots[id].find_children("*", "Label", true, false):
				if l.text == short_name:
					var px: int = l.get_theme_font_size("font_size")
					assert_lte(UiStyle.FONT.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x, l.size.x, "%s 이름이 안 잘림" % id)
					assert_gte(px, s.NAME_MIN_PX)


func test_slots_fallback_without_frame() -> void:
	var skin: Dictionary = DataDB.layout["card_skin"]
	var saved: String = skin["texture"]
	skin["texture"] = "res://assets/ui/__none__.png"
	var s: Control = load("res://scenes/stage_select.tscn").instantiate()
	add_child_autofree(s)
	await wait_process_frames(2)
	skin["texture"] = saved
	assert_eq(s.slot_size, s.SLOT, "틀이 없으면 칸 크기 그대로")
	assert_true(s.slots["stage_01"].get_theme_stylebox("normal") is StyleBoxFlat, "그림이 없으면 단색 상자(아트 규칙)")


## 마당 탭: 고른 탭만 금빛 구름 판 그림(다른 주요 버튼과 같음), 나머지는 단색, 잠긴 탭은 어두운 상자 + 흐린 글자.
## 탭을 바꾸면 그림도 따라 바뀐다. (2026-11-10 사용자: "탭 버튼 맞추고")
func test_tabs_gold_skin_follows_selection() -> void:
	assert_true(screen.tabs["folk"].get_theme_stylebox("normal") is StyleBoxTexture, "고른 탭은 구름 판")
	var locked: Button = screen.tabs["shrine"]
	assert_true(locked.has_theme_stylebox_override("disabled"), "잠긴 탭은 기본 회색 상자가 아님")
	assert_eq(locked.get_theme_color("font_disabled_color"), UiStyle.TEXT_DIM)
	var s := await _all_yards_screen()
	assert_true(s.tabs["shrine"].get_theme_stylebox("normal") is StyleBoxTexture)
	assert_true(s.tabs["folk"].get_theme_stylebox("normal") is StyleBoxFlat, "안 고른 탭은 단색")
	s.tabs["folk"].pressed.emit()
	await wait_process_frames(2)
	assert_true(s.tabs["folk"].get_theme_stylebox("normal") is StyleBoxTexture, "탭을 바꾸면 그림도 옮겨 감")
	assert_true(s.tabs["shrine"].get_theme_stylebox("pressed") is StyleBoxFlat, "눌림 상자도 단색으로 돌아옴")
	for t in s.tabs.values():
		assert_lte(t.get_combined_minimum_size().x, t.size.x, "그림 때문에 탭이 커지지 않음")


## QA: select_lineup_shows_guardians — 마당 고르기 아래에 수호물이 열린 순서로 줄지어 서고, 함께하는(열린) 수호물은 제 색 + 이름,
## 못 만난 수호물은 어두운 그림자 + 만날 마당을 보여 주며, 마당 칸·화면 밖과 겹치지 않고 탭을 막지 않는다.
## (2026-11-11 사용자: "마당 고르기랑 출진 준비 아래쪽 채우기")
func test_lineup_shows_owned_and_locked() -> void:
	var cfg: Dictionary = DataDB.layout["stage_select"]
	assert_eq(screen.lineup.size(), DataDB.guardians.size(), "수호물 전부")
	var owned := 0
	var last_x := -INF
	var last_unlock := 0
	var vp := screen.get_viewport_rect().size
	for id in screen.lineup:
		var v: UnitView = screen.lineup[id]
		var l: Label = screen.lineup_labels[id]
		var def: Dictionary = DataDB.guardians[id]
		assert_gt(v.position.x, last_x, "왼쪽에서 오른쪽으로")
		assert_gte(int(def["unlock_stage"]), last_unlock, "열리는 순서대로")
		last_x = v.position.x
		last_unlock = int(def["unlock_stage"])
		if SaveManager.has_met_guardian(id, DataDB.guardians, DataDB.stage_order):
			owned += 1
			assert_eq(v.modulate, Color.WHITE, "%s 제 색" % id)
			assert_eq(l.text, def["name"])
		else:
			assert_almost_eq(v.modulate.a, float(cfg["lineup_locked_alpha"]), 0.001, "%s 그림자" % id)
			assert_eq(l.text, str(cfg["lineup_locked_text"]) % int(def["unlock_stage"]), "만날 마당")
		assert_lte(l.get_minimum_size().x, l.size.x, "%s 글자가 제 칸 안" % id)
		assert_lte(l.position.y + l.size.y, vp.y, "화면 안")
		assert_eq(l.mouse_filter, Control.MOUSE_FILTER_IGNORE, "탭을 막지 않음")
		for sid in screen.slots:
			var r: Rect2 = screen.slots[sid].get_global_rect()
			assert_gte(l.global_position.y, r.end.y, "이름이 마당 칸 아래")
			assert_gte(v.position.y - float(cfg["lineup_unit_px"]), r.end.y - float(cfg["lineup_unit_px"]) * 0.25, "수호물이 마당 칸을 크게 가리지 않음")
	assert_gt(owned, 0)
	assert_lt(owned, screen.lineup.size(), "이 저장(2판까지 지킴)에선 못 만난 수호물이 있음")
	assert_eq(screen.lineup_caption.text, str(cfg["lineup_caption"]) % [owned, screen.lineup.size()])
	assert_lt(screen.lineup_caption.position.x + screen.lineup_caption.size.x, screen.lineup.values()[0].position.x, "안내 글이 첫 수호물 왼쪽")
	assert_no_new_orphans()
