extends GutTest
## 액막이 버튼: 카드바에 부적 그림 + 남은 횟수, 누르고 줄을 누르면 그 줄 정리·횟수 줄어듦·"액막이!" 글자,
## 다 쓰면 골라지지 않음. 담장에는 더 이상 비상 부적이 없다.

var battle: Node2D


func before_each() -> void:
	GameState.clear()
	SaveManager.data["tutorial_done"] = true
	battle = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)


func after_each() -> void:
	SaveManager.load_save()


func test_button_shows_icon_and_count() -> void:
	var b: CardView = battle.hud.amakki_button
	assert_not_null(b)
	assert_eq(b.find_children("*", "TalismanIconView", true, false).size(), 1, "부적 그림")
	assert_eq(b._name.text, Lang.t("액막이 %d") % battle.sim.amakki_left)
	assert_lte(b._name.get_minimum_size().x, b.size.x, "글자가 버튼 안")


func test_select_then_tap_lane_sweeps() -> void:
	var sim: BattleSim = battle.sim
	var s := sim._spawn_spirit("egg_ghost", 3, 6.0)
	var left := sim.amakki_left
	battle._on_card_pressed(UiStyle.AMAKKI_TOOL)
	assert_eq(battle.selected_card, UiStyle.AMAKKI_TOOL)
	assert_null(battle.hud._tip, "도구는 정보 창 없음")
	# 담장 칸(마당 밖 왼쪽)을 눌러도 그 줄
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = Vector2(battle.lay.wall_rect().get_center().x, battle.lay.row_center_y(3))
	battle._unhandled_input(e)
	assert_false(s.alive, "그 줄 잡귀 정리")
	assert_eq(sim.amakki_left, left - 1)
	assert_eq(battle.selected_card, "", "쓰고 나면 선택 풀림")
	assert_eq(battle.view.amakki_note.text, DataDB.layout["amakki"]["text"])
	await wait_process_frames(1)
	assert_eq(battle.hud.amakki_button._name.text, Lang.t("액막이 %d") % (left - 1), "남은 횟수 표시")


func test_used_up_cannot_select() -> void:
	battle.sim.amakki_left = 0
	battle._on_card_pressed(UiStyle.AMAKKI_TOOL)
	assert_eq(battle.selected_card, "", "다 쓰면 안 골라짐")


func test_no_wall_talismans() -> void:
	assert_eq(battle.view.find_children("*", "TalismanIconView", true, false).size(), 0, "담장 비상 부적 없음")
