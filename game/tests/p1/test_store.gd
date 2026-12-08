extends GutTest
## QA: trial_unlocks_with_purchase — 체험판(모바일 빌드)에선 무료 마당(해질녘)·무료 도전 판만 할 수 있고, 잠긴 판은 들어가는 길
## (begin_stage·resume_stage)에서 막히며, 마당 고르기의 잠긴 마당 탭·마지막 무료 판 결과 창의 "전체 열기"가 구매 창을 열고,
## 사거나 복원하면 저장되어 모든 판이 열린다. PC 빌드는 처음부터 전체판. 구매 창 글은 창 안. (2026-12-08)

const TEST_SAVE := "user://test_store_save.json"
var _orig_path := ""


func before_each() -> void:
	_orig_path = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_remove_save()
	SaveManager.load_save()
	SaveManager.data["tutorial_done"] = true
	GameState.clear()
	Store.force_trial = true
	Store.provider = Store.FakeProvider.new()
	Store.busy = false


func after_each() -> void:
	Store.force_trial = false
	_remove_save()
	SaveManager.save_path = _orig_path
	SaveManager.load_save()


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _labels(n: Node, out: Array = []) -> Array:
	if n is Label and n.visible:
		out.append(n)
	for c in n.get_children():
		_labels(c, out)
	return out


func test_pc_build_is_full() -> void:
	Store.force_trial = false
	assert_false(Store.is_trial_build(), "에디터·PC 빌드는 체험판이 아님")
	assert_true(Store.is_full())
	for id in ["stage_11", "stage_30", "challenge_02", "challenge_03"]:
		assert_true(Store.can_play(id), "%s 열림" % id)


func test_trial_locks_paid_yards_and_entry_paths() -> void:
	assert_false(Store.is_full())
	for id in ["stage_01", "stage_10", "challenge_01"]:
		assert_true(Store.can_play(id), "%s 무료" % id)
	for id in ["stage_11", "stage_20", "stage_21", "stage_30", "challenge_02", "challenge_03"]:
		assert_false(Store.can_play(id), "%s 잠김" % id)
	assert_eq(GameState.begin_stage("stage_11"), GameState.STAGE_SELECT_SCENE, "잠긴 판은 마당 고르기로")
	assert_eq(GameState.resume_stage("stage_21", ["talisman_stand", "haetae"]), GameState.STAGE_SELECT_SCENE)
	assert_ne(GameState.begin_stage("stage_02"), GameState.STAGE_SELECT_SCENE, "무료 판은 그대로 들어감")


func test_purchase_saves_and_unlocks() -> void:
	var fired := [0]
	Store.changed.connect(func(): fired[0] += 1)
	Store.purchase()
	assert_true(Store.busy, "처리 중")
	await wait_process_frames(2)
	assert_false(Store.busy)
	assert_eq(fired[0], 1, "전체판이 됨")
	assert_true(Store.is_full())
	assert_true(Store.can_play("stage_30"))
	SaveManager.load_save()
	assert_true(Store.is_full(), "저장에 남음")


func test_failed_purchase_and_restore() -> void:
	var reasons := []
	Store.failed.connect(func(r): reasons.append(r))
	Store.provider.fail_next = "cancelled"
	Store.purchase()
	await wait_process_frames(2)
	assert_false(Store.is_full(), "취소하면 그대로")
	Store.restore()
	await wait_process_frames(2)
	assert_eq(reasons, ["cancelled", "nothing_to_restore"], "산 적 없으면 복원할 것 없음")
	SaveManager.data["full_unlocked"] = true   # 다른 기기에서 산 기록이 복원된 것처럼
	Store.restore()
	await wait_process_frames(2)
	assert_true(Store.is_full())


func test_stage_select_sale_tabs_open_purchase() -> void:
	var s: Control = load("res://scenes/stage_select.tscn").instantiate()
	add_child_autofree(s)
	await wait_process_frames(2)
	assert_eq(s.current_yard, "folk", "체험판은 무료 마당에서 시작")
	var shrine: Button = s.tabs["shrine"]
	assert_false(shrine.disabled, "잠긴 마당 탭도 눌림(전체 열기 안내)")
	assert_not_null(shrine.get_node_or_null("SaleBadge"), "전체판 도장")
	shrine.pressed.emit()
	await wait_process_frames(2)
	assert_not_null(s.purchase_panel, "구매 창이 열림")
	assert_eq(s.current_yard, "folk", "잠긴 마당으로 넘어가지 않음")
	var vp: Vector2 = s.get_viewport_rect().size
	var pr: Rect2 = s.purchase_panel.panel.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, vp).encloses(pr), "창이 화면 안")
	for l in _labels(s.purchase_panel.panel):
		assert_true(pr.encloses(l.get_global_rect().grow(-1)), "글이 창 안: %s" % l.text.left(15))
	assert_true(s.purchase_panel.buy_button.text.contains(Store.price_text()), "가격이 버튼에")
	s.purchase_panel.buy_button.pressed.emit()
	await wait_process_frames(4)
	assert_true(Store.is_full())
	assert_null(s.purchase_panel, "사면 창이 닫힘")
	assert_null(s.tabs["shrine"].get_node_or_null("SaleBadge"), "도장이 걷힘")


func test_last_free_stage_result_offers_unlock() -> void:
	GameState.current_stage_id = "stage_10"
	GameState.selected_cards = PackedStringArray(DataDB.get_stage("stage_10")["cards"])
	var b: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	b.sim.result = BattleSim.Result.WON
	b.sim.battle_ended.emit(true, -1)
	await wait_seconds(1.0)
	var found: Button = null
	var stack: Array = [b.hud.result_panel]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is Button and n.text == DataDB.layout["store"]["result_button"]:
			found = n
		stack.append_array(n.get_children())
	assert_not_null(found, "\"전체 열기\" 버튼(다음 마당 대신)")
	# 판의 연결(사면 진짜 장면을 다음 마당으로 바꿈)은 끊고 신호만 확인 — 뒤 테스트를 막지 않게
	for c in b.hud.unlock_pressed.get_connections():
		b.hud.unlock_pressed.disconnect(c["callable"])
	var fired := [false]
	b.hud.unlock_pressed.connect(func(): fired[0] = true)
	found.pressed.emit()
	assert_true(fired[0])


func test_settings_restore_row_only_in_trial() -> void:
	var p := SettingsPanel.new()
	add_child_autofree(p)
	await wait_process_frames(1)
	assert_not_null(p.restore_button, "체험판엔 구매 복원 줄")
	Store.force_trial = false
	var p2 := SettingsPanel.new()
	add_child_autofree(p2)
	await wait_process_frames(1)
	assert_null(p2.restore_button, "PC 전체판엔 없음")
