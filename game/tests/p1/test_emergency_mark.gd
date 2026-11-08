extends GutTest
## 비상 부적 표시: 진짜 부적 모양(담장 칸 안), 터지면 흐려지고 무슨 일인지 글자로 알림 —
## 이 판 첫 번째는 긴 설명, 그 뒤는 짧게. 글자는 화면(마당) 안에 들어가고 끝나면 사라진다.
## (2026-11-08 사용자: "왼쪽 끝에 비상은 뭐야?")

var battle: Node2D


func before_each() -> void:
	GameState.clear()
	SaveManager.data["tutorial_done"] = true
	battle = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)


func after_each() -> void:
	SaveManager.load_save()


func test_marks_are_talismans_inside_wall() -> void:
	var view: BattleView = battle.view
	var w: Rect2 = battle.lay.wall_rect()
	assert_eq(view._emergency_marks.size(), battle.sim.rows, "줄마다 한 장")
	for m in view._emergency_marks:
		assert_true(m is EmergencyTalismanView, "부적 모양")
		assert_true(m.find_children("*", "Label", true, false).is_empty(), "글자 없음(모양으로 읽힘)")
		assert_gte(m.position.x, w.position.x, "담장 칸 안(왼쪽)")
		assert_lte(m.position.x + m.size.x, w.end.x, "담장 칸 안(오른쪽)")


func test_first_fire_explains_then_short() -> void:
	var view: BattleView = battle.view
	var em: Dictionary = DataDB.layout["emergency_mark"]
	battle.sim.emergency_fired.emit(2)
	assert_eq(view.emergency_note.text, em["text_first"], "첫 번째는 긴 설명")
	var g: Rect2 = battle.lay.grid_rect()
	var l: Label = view.emergency_note
	assert_lte(l.position.x + l.get_minimum_size().x, g.end.x, "글자가 마당 안(오른쪽으로 안 넘침)")
	battle.sim.emergency_fired.emit(4)
	assert_eq(view.emergency_note.text, em["text_again"], "두 번째부터는 짧게")
	await wait_seconds(float(em["text_sec"]) + 0.4)
	assert_false(is_instance_valid(l), "글자는 끝나면 사라짐")
	assert_lt(view._emergency_marks[2].modulate.a, 1.0, "쓴 부적은 흐림")
