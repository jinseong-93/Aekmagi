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
			if l.text == "지킴":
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
