extends GutTest
## QA: pause_menu_stops_and_resumes — ≡ 버튼(실제 탭)으로 메뉴가 열리면 판이 멈추고, 계속하기로 이어진다.
## 메뉴에서 다른 화면으로 가거나 판 화면이 사라지면 멈춤이 반드시 풀린다(안 풀리면 다음 화면이 얼어 버림).

var battle: Node2D


func before_each() -> void:
	GameState.clear()
	SaveManager.data["tutorial_done"] = true   # 안내 말풍선 없이(파일엔 안 씀)
	battle = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)


func after_each() -> void:
	get_tree().paused = false
	SaveManager.load_save()


func _tap(pos: Vector2) -> void:
	var window_pos: Vector2 = get_viewport().get_final_transform() * pos
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = window_pos
		e.global_position = window_pos
		get_viewport().push_input(e)
		await wait_process_frames(1)   # Button은 누름·뗌이 다른 프레임이어야 눌림으로 침


## 버튼 위에 마우스를 막는(STOP) 다른 우리 노드가 겹쳐 그려지지 않는지.
func _assert_nothing_covers(btn: Control) -> void:
	var r := btn.get_global_rect()
	var after := false
	for c in battle.find_children("*", "Control", true, false):
		if c == btn:
			after = true
			continue
		if after and c.is_visible_in_tree() and c.mouse_filter == Control.MOUSE_FILTER_STOP and not btn.is_ancestor_of(c):
			assert_false(c.get_global_rect().intersects(r), "%s가 메뉴 버튼을 가림" % c.name)


func _center(c: Control) -> Vector2:
	return c.global_position + c.size * 0.5


func _menu_button(text: String) -> Button:
	for b in battle.hud.pause_menu.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func test_menu_button_pauses_and_resume_continues() -> void:
	var sim: BattleSim = battle.sim
	# headless에선 GUT 자체 출력 창이 화면 오른쪽 위에 떠서 실제 탭을 가로챈다 → 우리 화면에 버튼을 가리는 게 없는지 확인 후 누름
	# (진짜 클릭은 xvfb 화면 확인에서 따로 확인)
	_assert_nothing_covers(battle.hud.menu_button)
	battle.hud.menu_button.pressed.emit()
	assert_true(get_tree().paused, "≡ 탭 → 멈춤")
	assert_not_null(battle.hud.pause_menu, "메뉴가 보임")
	# 멈춘 동안 기다리면 GUT 타이머도 멈추므로, 판(시뮬레이션을 돌리는 _process)이 꺼졌는지 직접 확인
	assert_false(battle.can_process(), "멈춘 동안 판이 안 돌아감(시간 안 흐름)")
	assert_true(battle.hud.pause_menu.can_process(), "메뉴는 멈춘 동안에도 눌림")
	var t: float = sim.time_sec
	var resume := _menu_button(Lang.t("계속하기"))
	assert_not_null(resume)
	resume.pressed.emit()
	assert_false(get_tree().paused, "계속하기 → 다시 진행")
	assert_null(battle.hud.pause_menu, "메뉴 닫힘")
	await wait_seconds(0.3)
	assert_gt(sim.time_sec, t, "다시 시간이 흐름")


func test_menu_has_retry_select_main_and_all_are_wired() -> void:
	battle.open_menu()
	for text in [Lang.t("계속하기"), Lang.t("다시 하기"), Lang.t("마당 고르기"), Lang.t("처음 화면")]:
		assert_not_null(_menu_button(text), text + " 버튼")
	for sig in [battle.hud.retry_pressed, battle.hud.select_pressed, battle.hud.main_pressed, battle.hud.resume_pressed]:
		assert_gt(sig.get_connections().size(), 0, "%s 연결됨" % sig.get_name())


func test_leaving_battle_while_paused_unpauses() -> void:
	battle.open_menu()
	assert_true(get_tree().paused)
	battle.free()
	assert_false(get_tree().paused, "판 화면이 사라지면 멈춤 풀림")


func test_menu_does_not_open_after_battle_end() -> void:
	battle.sim.result = BattleSim.Result.WON
	battle.open_menu()
	assert_false(get_tree().paused, "결과 화면에선 메뉴 안 열림")


func test_escape_toggles_menu() -> void:
	var e := InputEventAction.new()
	e.action = "ui_cancel"
	e.pressed = true
	Input.parse_input_event(e)
	await wait_process_frames(1)
	assert_true(get_tree().paused, "Esc → 멈춤")
	Input.parse_input_event(e)
	await wait_process_frames(1)
	assert_false(get_tree().paused, "Esc 다시 → 진행")


## 메뉴는 다른 UI(튜토리얼 말풍선·건너뛰기 등)보다 위에 그려진다.
func test_menu_draws_above_tutorial() -> void:
	SaveManager.data["tutorial_done"] = false
	SaveManager.data["cleared_stages"] = []
	var b2: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b2)
	await wait_process_frames(2)
	assert_not_null(b2.tutorial, "이 판엔 안내가 있음")
	b2.open_menu()
	var menu_z: int = b2.hud.pause_menu.z_index
	for c in b2.find_children("*", "CanvasItem", true, false):
		if c != b2.hud.pause_menu and not b2.hud.pause_menu.is_ancestor_of(c) and c.is_visible_in_tree():
			assert_lt(c.z_index, menu_z, "%s가 메뉴 위에 그려짐" % c.name)
	get_tree().paused = false


## 멈춤 메뉴 창은 결과·설정과 같은 한지 바탕이고, 버튼·제목은 단청 띠(창 안 여백) 안쪽에 있다.
## 그림이 없으면 어두운 단색 상자. (2026-11-10 "남은 곳도 하나씩 맞춰줘" ②)
func test_menu_uses_paper_panel() -> void:
	battle.open_menu()
	var panel: Panel = battle.hud.pause_panel
	assert_true(panel.get_theme_stylebox("panel") is StyleBoxTexture, "한지 창")
	var pad := UiStyle.panel_pad()
	for b in panel.find_children("*", "Button", true, false):
		assert_gte(b.position.x, pad, "%s 왼쪽이 띠에 안 닿음" % b.text)
		assert_lte(b.position.x + b.size.x, panel.size.x - pad, "%s 오른쪽" % b.text)
		assert_lte(b.position.y + b.size.y, panel.size.y - pad, "%s 아래" % b.text)
	var gold := 0
	for b in panel.find_children("*", "Button", true, false):
		if b.get_theme_stylebox("normal") is StyleBoxTexture:
			gold += 1
	assert_eq(gold, 1, "금빛 주요 버튼은 계속하기 하나")


func test_menu_fallback_without_paper() -> void:
	var skin: Dictionary = DataDB.layout["panel_skin"]
	var saved: String = skin["texture"]
	skin["texture"] = "res://assets/ui/__none__.png"
	battle.open_menu()
	skin["texture"] = saved
	assert_true(battle.hud.pause_panel.get_theme_stylebox("panel") is StyleBoxFlat, "그림이 없으면 단색 상자(아트 규칙)")
