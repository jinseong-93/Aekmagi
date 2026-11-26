extends GutTest
## QA: ending_rolls_after_last_yard — 모든 마당을 지킨 결과 창의 "끝맺음"으로 끝맺음 화면이 열리고,
## 마당 셋(그 마당 수호물·잡귀·모은 별) → 맺음말 → 만든 사람(엔진 라이선스·빈 이름 줄 없음) → "끝" 차례이며,
## 누르면 넘어가고 건너뛰기는 바로 "끝", 첫 화면 "만든 사람"은 크레딧부터, 글은 화면 안. 2026-11-26

const Ending := preload("res://scenes/ending.gd")


func after_each() -> void:
	GameState.ending_credits_only = false
	SaveManager.load_save()


func _open(credits_only: bool) -> Control:
	GameState.ending_credits_only = credits_only
	var e: Control = load("res://scenes/ending.tscn").instantiate()
	add_child_autofree(e)
	await wait_process_frames(2)
	return e


func _labels(n: Node, out: Array = []) -> Array:
	if n is Label:
		out.append(n)
	for c in n.get_children():
		_labels(c, out)
	return out


func test_yard_lists() -> void:
	var folk := Ending.yard_guardians("folk")
	assert_eq(folk.size(), 5, "첫 마당 수호물 다섯(처음부터 있던 것 포함)")
	assert_eq(folk.slice(2), ["jangseung", "cheongsachorong", "dokkaebi"], "열린 순서")
	assert_eq(Ending.yard_guardians("palace"), ["bangsangsi", "deumeu", "cheoyong"])
	assert_true(Ending.yard_spirits("palace").has("daejeok"))
	assert_false(Ending.yard_spirits("shrine").has("egg_ghost"), "앞 마당 잡귀는 안 섞임")
	var st := Ending.stage_stars("folk")
	assert_eq(st.y, 10 * DataDB.balance["stars"].size())


func test_full_order_and_text_fits() -> void:
	var e := await _open(false)
	var seen := []
	for i in 10:
		seen.append(e.kind)
		var vp: Vector2 = e.vp
		for l in _labels(e.layer):
			if e.kind == e.Page.CREDITS:
				continue   # 크레딧은 화면 밖에서 흘러 들어옴
			var r: Rect2 = l.get_global_rect()
			assert_true(r.position.x >= -1 and r.end.x <= vp.x + 1, "글이 화면 안(가로): %s" % l.text.left(20))
			assert_true(r.end.y <= vp.y + 1, "글이 화면 안(세로): %s" % l.text.left(20))
		if e.kind == e.Page.END:
			break
		e.next_step()
		await wait_process_frames(2)
	assert_eq(seen, [e.Page.YARD, e.Page.YARD, e.Page.YARD, e.Page.CLOSING, e.Page.CREDITS, e.Page.END])
	assert_not_null(e.back_button)
	assert_eq(e.back_button.text, DataDB.layout["ending"]["back_button"])
	assert_false(e.skip_button.visible, "끝 장엔 건너뛰기 없음")


func test_credits_have_license_and_skip_blank_names() -> void:
	var e := await _open(true)
	assert_eq(e.kind, e.Page.CREDITS, "첫 화면 만든 사람은 크레딧부터")
	var texts := _labels(e.credits_box).map(func(l): return l.text)
	assert_true(texts.has(Engine.get_license_text()), "엔진 라이선스 원문")
	for c in DataDB.layout["ending"]["credits"]:
		if str(c["name"]).strip_edges() == "":
			assert_false(texts.has(c["role"]), "이름이 빈 줄(%s)은 안 나옴" % c["role"])
		else:
			assert_true(texts.has(c["name"]))
	e.skip_button.pressed.emit()
	await wait_process_frames(2)
	assert_eq(e.kind, e.Page.END, "건너뛰기 → 끝")
	assert_eq(e.back_button.text, DataDB.layout["ending"]["back_button_menu"], "첫 화면에서 왔으면 처음으로")


func test_tap_advances() -> void:
	var e := await _open(false)
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	e._gui_input(ev)
	await wait_process_frames(2)
	assert_eq(e.step, 1, "누르면 다음 장")


func test_main_menu_has_credits_button() -> void:
	var m: Control = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(m)
	await wait_process_frames(2)
	assert_not_null(m.credits_button)
	assert_eq(m.credits_button.text, DataDB.layout["ending"]["menu_button"])
	assert_false(m.credits_button.get_global_rect().intersects(m.help_button.get_global_rect()), "도움말과 안 겹침")
	assert_true(m.credits_button.get_global_rect().intersects(Rect2(Vector2.ZERO, m.get_viewport_rect().size)), "화면 안")
