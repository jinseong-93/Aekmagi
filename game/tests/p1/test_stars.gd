extends GutTest
## QA: stars_earned_and_saved — 별 3개(data/balance.json stars): 지키기 / 액막이 없이 / 담장 2칸 밖에서.
## 판정은 sim 값만 읽고, 한 번 받은 별은 저장돼 계속 남으며(좋은 판끼리 합침), 결과 화면·마당 고르기에 보인다.

const TEST_SAVE := "user://test_stars_save.json"
var _orig := ""


func before_each() -> void:
	_orig = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_rm()
	SaveManager.load_save()
	GameState.clear()


func after_each() -> void:
	_rm()
	SaveManager.save_path = _orig
	SaveManager.load_save()
	Engine.time_scale = 1.0


func _rm() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _cells() -> float:
	for c in DataDB.balance["stars"]:
		if c["type"] == "far_from_wall":
			return float(c["cells"])
	return 0.0


func test_evaluate_conditions() -> void:
	var sim := SimFactory.make()
	assert_eq(Stars.evaluate(sim, false), [false, false, false], "지면 별 없음")
	assert_eq(Stars.evaluate(sim, true), [true, true, true], "잡귀가 안 왔고 액막이 안 씀 → 셋 다")
	sim.closest_spirit_x = _cells() - 0.1
	assert_eq(Stars.evaluate(sim, true), [true, true, false], "담장 가까이 오면 셋째 별 없음")
	SimFactory.put_spirit(sim, "egg_ghost", 2, 5.0)
	assert_true(sim.use_amakki(2))
	assert_eq(Stars.evaluate(sim, true), [true, false, false], "액막이를 쓰면 둘째 별 없음")


func test_sim_tracks_closest_spirit() -> void:
	var sim := SimFactory.make()
	var s := SimFactory.put_spirit(sim, "egg_ghost", 1, 4.0)
	SimFactory.run_seconds(sim, 5.0)
	assert_almost_eq(sim.closest_spirit_x, s.x, 0.01, "잡귀가 가장 가까이 온 거리")


func test_save_keeps_best_and_totals() -> void:
	assert_eq(SaveManager.get_stars("stage_01"), [false, false, false])
	assert_true(SaveManager.record_stars("stage_01", [true, false, true]))
	assert_false(SaveManager.record_stars("stage_01", [true, false, false]), "더 못한 판은 바꾸지 않음")
	assert_true(SaveManager.record_stars("stage_01", [true, true, false]))
	SaveManager.load_save()
	assert_eq(SaveManager.get_stars("stage_01"), [true, true, true], "판마다 받은 별을 합쳐 저장")
	SaveManager.record_stars("stage_02", [true, false, false])
	assert_eq(SaveManager.total_stars(), 4)


func test_old_save_without_stars_loads() -> void:
	var f := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	f.store_string(JSON.stringify({"version": 1, "cleared_stages": ["stage_01"]}))
	f.close()
	SaveManager.load_save()
	assert_eq(SaveManager.get_stars("stage_01"), [false, false, false], "별이 생기기 전 저장도 열림")
	assert_eq(SaveManager.total_stars(), 0)


func test_result_panel_shows_stars_and_saves() -> void:
	SaveManager.data["tutorial_done"] = true
	var battle: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)
	battle.sim.closest_spirit_x = 0.5   # 담장 가까이 왔음
	battle.sim.battle_ended.emit(true, -1)
	await wait_seconds(2.0)
	var stars: Array = battle.hud.result_stars
	assert_eq(stars.size(), DataDB.balance["stars"].size(), "결과에 별 3개")
	assert_true(stars[0].earned and stars[1].earned and not stars[2].earned, "받은 별만 금빛")
	assert_eq(stars[0].scale, Vector2.ONE, "톡 튀어나온 뒤 제 크기")
	var r: Rect2 = battle.hud.result_panel.get_global_rect()
	for s in stars:
		assert_true(r.encloses(s.get_global_rect()), "별이 패널 안")
	assert_eq(SaveManager.get_stars(battle.stage_id), [true, true, false], "저장됨")


func test_stage_select_shows_stars() -> void:
	SaveManager.mark_cleared("stage_01")
	SaveManager.record_stars("stage_01", [true, true, false])
	SaveManager.mark_cleared("stage_02")   # 새 수호물이 있는 칸
	var sel: Node = load("res://scenes/stage_select.tscn").instantiate()
	add_child_autofree(sel)
	await wait_process_frames(2)
	var icons := sel.find_children("*", "StarIcon", true, false)
	var earned := 0
	for s in icons:
		earned += int(s.earned)
	assert_eq(earned, 2 + 1, "칸의 별 2개 + 제목 옆 큰 별")
	# 칸 안의 다른 그림·글자(잡귀·새 수호물·지킴 도장)와 겹치지 않음 — 2026-11-09 새 수호물 그림과 겹쳤던 실수
	for s in icons:
		var slot: Control = s.get_parent()
		if not slot is Button:
			continue
		for other in slot.get_children():
			if other is Control and other != s and not other is StarIcon and other.visible:
				var o_rect := Rect2(other.position, other.size)
				if other.rotation != 0.0:
					o_rect = o_rect.grow(12)
				assert_false(Rect2(s.position, s.size).intersects(o_rect), "별이 %s와 겹침" % other.name)
	assert_string_contains(sel.star_total.text, "2 / %d" % (DataDB.stage_order.size() * DataDB.balance["stars"].size()))
