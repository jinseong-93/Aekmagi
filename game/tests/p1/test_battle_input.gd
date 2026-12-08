extends GutTest
## 실제 입력 경로 확인: 화면 탭 이벤트 → 카드 선택 → 칸 탭 → 배치, 부적 탭 → 줍기.
## (봇은 sim을 직접 부르므로 이 경로는 봇이 검사하지 못한다.)

var battle: Node2D


func before_each() -> void:
	GameState.clear()
	battle = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)


## pos는 게임 화면(1920 기준) 좌표. 실제 터치처럼 창 좌표로 바꿔 넣는다
## (headless는 창 크기가 0이라 늘이기 변환이 1이 아니다).
func _tap(pos: Vector2) -> void:
	var window_pos: Vector2 = get_viewport().get_final_transform() * pos
	for pressed in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = pressed
		e.position = window_pos
		e.global_position = window_pos
		get_viewport().push_input(e)
	await wait_process_frames(1)


func _card(card_id: String) -> CardView:
	for c in battle.hud._cards:
		if c.card_id == card_id:
			return c
	return null


func test_tap_card_then_cell_places_guardian() -> void:
	var sim: BattleSim = battle.sim
	var card := _card("haetae")
	await _tap(card.global_position + card.size * 0.5)
	assert_eq(battle.selected_card, "haetae", "카드 탭 → 선택")
	await _tap(battle.lay.cell_rect(2, 3).get_center())
	assert_not_null(sim.guardian_at(2, 3), "칸 탭 → 배치")
	assert_eq(battle.selected_card, "", "배치 후 선택 해제")


func test_tap_drop_collects() -> void:
	var sim: BattleSim = battle.sim
	sim.spawn_drop(BattleSim.DropKind.PRODUCED, 25, 1, 4.5)
	await wait_process_frames(2)
	var d: BattleSim.Drop = sim.drops.back()
	var before := sim.talisman
	await _tap(battle.view._views[d.uid].position)
	assert_eq(sim.talisman, before + 25, "부적 탭 → 부적 증가")


func test_tap_remove_then_guardian_removes() -> void:
	var sim: BattleSim = battle.sim
	assert_true(sim.place("talisman_stand", 3, 2))
	var tool: CardView = battle.hud._remove_button
	await _tap(tool.global_position + tool.size * 0.5)
	assert_eq(battle.selected_card, UiStyle.REMOVE_TOOL, "거두기 선택")
	await _tap(battle.lay.cell_rect(3, 2).get_center())
	assert_null(sim.guardian_at(3, 2), "탭한 칸의 수호물이 거둬짐")
	assert_eq(battle.selected_card, "", "거둔 뒤 선택 해제")


func test_victory_slowmo_restores_time_scale_on_leave() -> void:
	var before := Engine.time_scale
	battle._victory_slowmo()
	assert_lt(Engine.time_scale, before, "승리 순간 느려짐")
	battle.get_parent().remove_child(battle)  # 슬로모션 도중 화면을 떠남
	assert_eq(Engine.time_scale, before, "떠나면 원래 속도로")
	add_child(battle)


func test_talisman_counter_counts_up_to_exact_value() -> void:
	var sim: BattleSim = battle.sim
	sim.spawn_drop(BattleSim.DropKind.PRODUCED, 25, 1, 4.5)
	sim.collect_drop(sim.drops.back().uid)
	await wait_seconds(0.6)
	assert_eq(battle.hud._talisman_label.text, str(sim.talisman), "다 세고 나면 정확한 값")


func test_tap_skips_result_animation() -> void:
	battle.hud.show_result(true, {"has_next": true, "unlocked_ids": []})
	await wait_process_frames(2)
	await _tap(Vector2(50, 600))
	await wait_process_frames(1)
	var dim: ColorRect = battle.hud.get_child(battle.hud.get_child_count() - 1)
	assert_almost_eq(dim.color.a, 0.45, 0.01, "탭하면 결과 연출이 바로 끝남")


## 정보 창(2026-11-08 사용자: "클릭 한 시점에 해당 건물의 정보가 … 적을 눌러도 마찬가지로")
func _info_title() -> String:
	var tip: Panel = battle.hud._tip
	return tip.get_child(0).text if tip else ""


func test_tap_card_shows_info_and_hides_on_deselect() -> void:
	var card := _card("haetae")
	await _tap(card.global_position + card.size * 0.5)
	assert_eq(_info_title(), DataDB.guardians["haetae"]["name"], "카드를 고르는 순간 정보")
	await _tap(card.global_position + card.size * 0.5)
	assert_null(battle.hud._tip, "다시 눌러 선택을 풀면 닫힘")


func test_info_closes_after_placing() -> void:
	var card := _card("haetae")
	await _tap(card.global_position + card.size * 0.5)
	await _tap(battle.lay.cell_rect(2, 3).get_center())
	assert_not_null(battle.sim.guardian_at(2, 3))
	assert_null(battle.hud._tip, "놓으면 닫힘")


func test_tap_placed_guardian_shows_live_hp() -> void:
	var sim: BattleSim = battle.sim
	assert_true(sim.place("haetae", 2, 3))
	await wait_process_frames(1)
	await _tap(battle.lay.cell_rect(2, 3).get_center())
	assert_eq(_info_title(), DataDB.guardians["haetae"]["name"], "놓인 수호물을 누르면 정보")
	var g := sim.guardian_at(2, 3)
	g.hp -= 50.0
	await wait_process_frames(1)
	assert_string_contains(battle.hud._info_line.text, str(ceili(g.hp)), "체력이 실시간으로 바뀜")
	await _tap(battle.lay.cell_rect(4, 6).get_center())
	assert_null(battle.hud._tip, "빈 곳을 누르면 닫힘")


## 2026-11-08 사용자: "각 건물을 눌럿을때 데미지도 표시해줬으면 좋겠어" — 카드·놓인 수호물·잡귀 모두 공격 수치 줄.
func test_info_shows_damage() -> void:
	var speed := float(DataDB.balance["game_speed"])
	var shoot: Dictionary = DataDB.guardians["haetae"]["abilities"][0]
	battle.hud.show_card_info("haetae")
	assert_not_null(battle.hud._stat_line, "카드 정보에 공격 줄")
	var shoot_line := Lang.t("피해 %d · %.1f초마다") % [int(shoot["damage"]), float(shoot["interval_sec"]) / speed]
	assert_string_contains(battle.hud._stat_line.text, shoot_line, "피해와 시간(실제 초)")
	assert_true(battle.sim.place("haetae", 1, 2))
	await wait_process_frames(1)
	await _tap(battle.lay.cell_rect(1, 2).get_center())
	assert_string_contains(battle.hud._stat_line.text, shoot_line, "놓인 수호물도")
	var s: BattleSim.Spirit = battle.sim._spawn_spirit("egg_ghost", 3, 6.5)
	await wait_process_frames(2)
	await _tap(battle.view.unit_rect(s.uid).get_center())
	assert_string_contains(battle.hud._stat_line.text, Lang.t("무는 힘 초당 %d").get_slice("%", 0), "잡귀는 무는 힘")
	for id in DataDB.guardians:
		assert_ne(Hud.stat_line(DataDB.guardians[id], false, speed), "", "%s 공격 줄 있음" % id)
		# 능력이 있는 수호물이 "공격 없음"으로 나오면 안 됨(2026-11-11 소금 단지·엄나무·체가 그렇게 나왔음)
		assert_eq(Hud.stat_line(DataDB.guardians[id], false, speed) == Lang.t("공격 없음 · 버티기"), DataDB.guardians[id]["abilities"].is_empty(), "%s: 능력이 없을 때만 '버티기'" % id)
		battle.hud.show_card_info(id)
		assert_false(battle.hud._stat_line.text.contains("\n"), "%s 공격 줄이 한 줄에 들어감(줄 끝에 ·가 매달리지 않게)" % id)


func test_tap_spirit_shows_info_and_closes_when_it_dies() -> void:
	var sim: BattleSim = battle.sim
	var s := sim._spawn_spirit("egg_ghost", 3, 6.5)
	await wait_process_frames(2)
	var r: Rect2 = battle.view.unit_rect(s.uid)
	await _tap(r.get_center())
	assert_eq(_info_title(), DataDB.spirits["egg_ghost"]["name"], "잡귀를 누르면 정보")
	sim._kill_spirit(s)
	await wait_process_frames(2)
	assert_null(battle.hud._tip, "잡귀가 사라지면 창도 닫힘")


func test_camera_at_rest_matches_no_camera() -> void:
	var cam: Camera2D = battle.view.camera
	assert_not_null(cam)
	assert_eq(cam.position, battle.lay.viewport_size * 0.5, "평소엔 화면 가운데")
	assert_eq(cam.zoom, Vector2.ONE)


# QA ui_text_no_overflow: 정보 창의 글자가 창 안에 들어간다(2026-11-08 장승 설명 둘째 줄이 잘렸던 실수).
# 카드(수호물 전부) + 놓인 수호물 + 잡귀 전부.
func test_info_text_fits_for_every_guardian_and_spirit() -> void:
	GameState.current_stage_id = DataDB.stage_order[-1]
	var full: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(full)
	await wait_process_frames(2)
	GameState.clear()
	var sim: BattleSim = full.sim
	var checks := []
	# 카드 정보 창은 카드바에 없는 카드도 띄울 수 있음(출진 준비로 손패가 줄어도 모든 수호물을 검사 — 2026-11-09)
	for id in DataDB.guardians:
		checks.append(func(): full.hud.show_card_info(id))
	for id in DataDB.spirits:
		var s := sim._spawn_spirit(id, 2, 7.0)
		checks.append(func(): full.hud.show_unit_info(s, true, Rect2(900, 600, 100, 120)))
	for i in checks.size():
		checks[i].call()
		await wait_process_frames(1)
		var tip: Panel = full.hud._tip
		for child in tip.get_children():
			if child is Label:
				var bottom: float = child.position.y + child.get_line_count() * child.get_line_height()
				assert_lte(bottom, tip.size.y, "%d번째 정보 창 글자가 아래로 넘침" % i)
				assert_lte(child.position.x + child.get_minimum_size().x, tip.size.x, "%d번째 정보 창 글자가 옆으로 넘침" % i)
		assert_gte(tip.position.x, 0.0)
		assert_lte(tip.position.x + tip.size.x, full.lay.viewport_size.x, "창이 화면 안")
		full.hud.hide_info()


## 소리-화면 맞춤: 도깨비 치켜드는 소리는 데이터의 준비 시간(windup_sec)이 끝나는 순간에 같이 끝난다.
func test_smash_windup_sound_ends_at_hit() -> void:
	var windup := 0.0
	for a in DataDB.guardians["dokkaebi"]["abilities"]:
		if a["type"] == "smash":
			windup = float(a["windup_sec"])
	var length := Audio.sfx_length("smash_windup")
	assert_gt(length, 0.0, "치켜드는 소리 파일이 있어야 함")
	var end := BattleView.windup_sfx_delay(windup) + length
	assert_almost_eq(end, maxf(windup, length), 0.02, "소리 끝 %.2f초 vs 강타 %.2f초" % [end, windup])


## 한국어 줄바꿈은 어절 단위: 낱말 가운데서 끊지 않고("계/속" X), 각 줄은 폭 안에 든다.
func test_wrap_words_breaks_only_at_spaces() -> void:
	var text := "잘했어요! 부적을 모아 수호물을 더 놓으세요. 잡귀가 담장에 닿으면 비상 부적이 한 번 막아 줘요."
	var width := 400.0
	var wrapped := UiStyle.wrap_words(text, UiStyle.FONT_REGULAR, 30, width)
	var lines := wrapped.split("\n")
	assert_gt(lines.size(), 1, "이 폭이면 여러 줄")
	assert_eq(" ".join(lines), text, "줄바꿈 자리가 원래 띄어쓰기 자리(낱말이 안 쪼개짐)")
	for line in lines:
		assert_lte(UiStyle.FONT_REGULAR.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x, width, "줄이 폭 안: " + line)


## 배경 배치: 어느 화면비든 그림이 화면 가로를 다 덮고, 그림 속 대문 가운데가 잡귀 등장 구역(마당 오른쪽 ~ 화면 끝) 안에 온다.
## (2026-11-08 16:9에서 대문이 반쯤 잘려 '민속촌 분위기'가 안 나던 문제)
func test_background_covers_screen_and_shows_gate() -> void:
	var tex: Texture2D = load(BattleView.BG_PATH)
	var frac := float(DataDB.layout["scene"]["bg_gate_center_frac"])
	var usable := float(DataDB.layout["scene"]["bg_usable_width_frac"])
	var rows := int(DataDB.balance["grid"]["rows"])
	var cols := int(DataDB.balance["grid"]["cols"])
	for vp in [Vector2(1920, 1440), Vector2(1920, 1080), Vector2(2340, 1080)]:   # 4:3은 expand라 세로가 늘어남
		var lay := BattleLayout.new(DataDB.layout, rows, cols, vp, 0.0)
		var spawn := lay.x_to_px(float(DataDB.balance["lane"]["spawn_x_cells"]))
		var r := BattleView.bg_rect(tex.get_size(), vp, spawn, frac, usable)
		assert_lte(r.position.x, 0.0, "%s: 왼쪽이 비지 않음" % vp)
		assert_gte(r.position.x + r.size.x * usable, vp.x - 0.5, "%s: 워터마크 있는 오른쪽 끝은 화면 밖" % vp)
		assert_gte(r.size.y, vp.y, "%s: 아래가 비지 않음" % vp)
		assert_almost_eq(r.size.x / r.size.y, tex.get_width() / float(tex.get_height()), 0.001, "%s: 그림 비율 그대로(찌그러지지 않음)" % vp)
		var gate := r.position.x + frac * r.size.x
		assert_between(gate, lay.grid_rect().end.x, vp.x, "%s: 대문 가운데가 등장 구역 안(%.0f)" % [vp, gate])


## 줄 묶음은 화면 아래에 붙고, 카드바와 첫 줄 사이는 풍경 띠로 남는다(풍경이 수호물 뒤를 지나가지 않게).
func test_grid_sits_at_bottom_leaving_scenery_band() -> void:
	var rows := int(DataDB.balance["grid"]["rows"])
	var cols := int(DataDB.balance["grid"]["cols"])
	for vp in [Vector2(1920, 1080), Vector2(2340, 1080), Vector2(1920, 1440)]:
		var lay := BattleLayout.new(DataDB.layout, rows, cols, vp, 0.0)
		assert_almost_eq(lay.grid_rect().end.y, vp.y - float(DataDB.layout["bottom_margin_px"]), 0.5, "%s: 아래 여백 위에 붙음" % vp)
		assert_gte(lay.grid_top(), float(DataDB.layout["card_bar_px"]), "%s: 카드바와 안 겹침" % vp)
		assert_lte(lay.grid_rect().end.x, vp.x, "%s: 마당이 화면 안" % vp)


## 게임 속도: 실제 1초에 게임 시간이 balance.game_speed초 흐른다(판정은 같은 고정 틱이라 결과·봇은 그대로).
func test_game_speed_scales_sim_time() -> void:
	var sim: BattleSim = battle.sim
	var t0: float = sim.time_sec
	for i in 60:
		battle._process(1.0 / 60.0)   # 실제 1초
	var speed := float(DataDB.balance["game_speed"])
	assert_almost_eq(sim.time_sec - t0, speed, sim.dt * 1.01, "실제 1초 = 게임 %.1f초" % speed)
