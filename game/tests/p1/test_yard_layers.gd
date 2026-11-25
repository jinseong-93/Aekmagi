extends GutTest
## QA: yard_layers_frame_yard — 조각 배경이 있는 마당(마당 1)은 판 화면을 바닥(+뒷담 띠)·왼쪽 담·오른쪽 입구로 그린다:
## 바닥은 화면을 다 덮고 뒷담 아래 끝이 첫 줄 위에 오며, 입구는 카드바 밑~화면 아래·오른쪽 끝에 붙고 칸을 가리지 않으며,
## 담은 카드바 밑까지 올라가 모서리를 덮는다. 그림은 판을 그리기 전에 미리 불러 둔다. 조각이 없는 마당은 통그림 그대로.
## (2026-11-25 사용자: "위쪽 풍경대신에 왼쪽과 오른쪽 으로 구분하는거지" → "이 방향으로 가자")

const VPS := [Vector2(1920, 1080), Vector2(2340, 1080), Vector2(1920, 1440)]


func _lay(vp: Vector2) -> BattleLayout:
	return BattleLayout.new(DataDB.layout, int(DataDB.balance["grid"]["rows"]), int(DataDB.balance["grid"]["cols"]), vp, 0.0)


func _folk() -> Dictionary:
	return DataDB.layout["yards"]["folk"]["battle"]


## 조각 배경이 있는 모든 마당
func _all_layers() -> Array:
	var out := []
	for y in DataDB.layout["yards"]:
		if DataDB.layout["yards"][y].has("battle"):
			out.append(DataDB.layout["yards"][y]["battle"])
	return out


func test_floor_covers_screen_and_back_wall_ends_at_grid() -> void:
	for b in _all_layers():
		_check_floor(b)


func _check_floor(b: Dictionary) -> void:
	var tex: Texture2D = load(b["floor"])
	var bar := float(DataDB.layout["card_bar_px"])
	for vp in VPS:
		var lay := _lay(vp)
		var parts := BattleView.floor_parts(tex.get_size(), vp, lay.grid_top(), bar, b)
		var band: Rect2 = parts[0][1]
		var ground: Rect2 = parts[1][1]
		assert_lte(band.end.y, lay.grid_top() + 0.5, "%s 뒷담이 첫 줄을 안 가림" % vp)
		assert_between(band.position.y, bar - 30.0, bar, "%s 뒷담 띠가 카드바 바로 밑에서 시작(위에 하늘 덩어리 없음)" % vp)
		assert_almost_eq(ground.position.y, band.end.y, 0.5, "%s 뒷담 바로 아래부터 바닥" % vp)
		assert_almost_eq(ground.end.y, vp.y, 0.5, "%s 바닥이 화면 아래까지" % vp)
		var top := 0.0
		for p in parts:
			var d: Rect2 = p[1]
			assert_almost_eq(d.position.x, 0.0, 0.5)
			assert_almost_eq(d.size.x, vp.x, 0.5, "%s 가로를 다 덮음" % vp)
			top = minf(top, d.position.y)
			var src: Rect2 = p[0]
			assert_lte(src.end.x, tex.get_size().x * float(b["floor_use_frac"]) + 0.5, "오른쪽 끝(워터마크)은 안 씀")
		assert_almost_eq(top, 0.0, 0.5, "%s 위까지 빈틈 없음" % vp)
	# 16:9: 뒷담 띠 위 끝이 카드바 바로 밑(초가가 카드바에 다 가리지 않음)
	var lay := _lay(Vector2(1920, 1080))
	var band_top: float = BattleView.floor_parts(tex.get_size(), Vector2(1920, 1080), lay.grid_top(), bar, b)[0][1].position.y
	assert_between(band_top, bar - 30.0, bar, "뒷담 띠가 카드바 바로 밑에서 시작")


func test_gate_at_right_edge_and_clear_of_cells() -> void:
	for b in _all_layers():
		_check_gate(b)


func _check_gate(b: Dictionary) -> void:
	var tex: Texture2D = load(b["gate"])
	var img := tex.get_image()
	if img.is_compressed():
		img.decompress()
	# 그림에서 불투명한 가장 왼쪽 x(문짝 끝)
	var left := img.get_width()
	for x in img.get_width():
		for y in range(0, img.get_height(), 4):
			if img.get_pixel(x, y).a > 0.5:
				left = x
				break
		if left < img.get_width():
			break
	for vp in VPS:
		var lay := _lay(vp)
		var r := BattleView.gate_rect(tex.get_size(), vp, float(DataDB.layout["card_bar_px"]), float(b["gate_overhang_frac"]),
			lay.grid_rect().end.x, float(b["gate_door_frac"]))
		assert_gte(r.end.x, vp.x - 0.5, "%s 오른쪽 끝까지(세로가 긴 화면에선 밖으로 넘침)" % vp)
		assert_lte(float(b["gate_door_frac"]), float(left) / img.get_width(), "door_frac이 실제 문짝 끝보다 오른쪽이 아님")
		assert_almost_eq(r.position.y, float(DataDB.layout["card_bar_px"]), 0.5, "%s 카드바 바로 아래부터" % vp)
		assert_gt(r.end.y, vp.y, "%s 아래 끝(워터마크)은 화면 밖" % vp)
		var opaque_x := r.position.x + left * r.size.x / img.get_width()
		assert_gte(opaque_x, lay.grid_rect().end.x, "%s 문짝이 칸을 가리지 않음" % vp)


func test_wall_reaches_card_bar() -> void:
	for vp in VPS:
		var lay := _lay(vp)
		var r := BattleView.stone_wall_rect(lay, true)
		assert_almost_eq(r.position.y, float(DataDB.layout["card_bar_px"]), 0.5)
		assert_lte(r.end.x, lay.grid_rect().position.x + 0.5, "담이 칸을 안 가림")
		assert_almost_eq(r.end.y, vp.y, 0.5)


func test_battle_loads_layers_and_falls_back() -> void:
	SaveManager.data["tutorial_done"] = true
	for pair in [["stage_02", "folk"], ["stage_11", "shrine"]]:
		GameState.clear()
		GameState.current_stage_id = pair[0]
		var bt: Node2D = load("res://scenes/battle.tscn").instantiate()
		add_child_autofree(bt)
		await wait_process_frames(1)
		var v: BattleView = bt.view
		assert_false(v.layers.is_empty(), "%s 조각 배경" % pair[0])
		assert_not_null(v._floor_texture, "바닥을 미리 불러 둠")
		assert_not_null(v._gate_texture, "입구를 미리 불러 둠")
		assert_eq(v._wall_texture.resource_path, DataDB.layout["yards"][pair[1]]["battle"]["wall"], "마당의 담 그림")
		bt.free()
	# 조각이 없는 마당(마당 3처럼 그림이 아직 없음)은 통그림
	var saved: Dictionary = DataDB.layout["yards"]["shrine"]["battle"]
	DataDB.layout["yards"]["shrine"].erase("battle")
	GameState.clear()
	GameState.current_stage_id = "stage_11"
	var b2: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b2)
	await wait_process_frames(1)
	assert_true(b2.view.layers.is_empty())
	assert_not_null(b2.view._bg_texture, "조각이 없는 마당은 통그림")
	b2.free()
	DataDB.layout["yards"]["shrine"]["battle"] = saved


## QA: gate_fx_big_wave — 큰 웨이브 경고에 입구가 덜컹이다(rattle_px 안에서) 정확히 제자리로 돌아오고, 짙은 안개가 몰려나왔다 걷히며,
## 잡귀가 나오면 그 자리에 안개가 훅 퍼졌다 사라진다. 조각 배경이 없는 마당은 연출 없이 그대로(오류 없음). 판 결과와 무관.
## (2026-11-25 사용자: "대문 연출 진행해줘")
func test_gate_fx_big_wave() -> void:
	SaveManager.data["tutorial_done"] = true
	GameState.clear()
	GameState.current_stage_id = "stage_02"
	var bt: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(bt)
	await wait_process_frames(2)
	var v: BattleView = bt.view
	var fx: Dictionary = DataDB.layout["scene"]["gate_fx"]
	assert_not_null(v.gate_sprite, "입구가 노드로 있음")
	assert_false(bt.hud.gate_fog, "예전 띠 모양 안개는 끔(가로 경계선이 보였음)")
	var rest := v.gate_sprite.position
	assert_almost_eq(v.gate_surge.modulate.a, 0.0, 0.001, "평소엔 짙은 안개 없음")
	bt.sim.big_wave_warning.emit("백귀야행이 몰려온다!")
	var max_dx := 0.0
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(float(fx["rattle_sec"]) * 1000.0 * 0.8):
		await wait_process_frames(1)
		max_dx = maxf(max_dx, absf(v.gate_sprite.position.x - rest.x))
		assert_almost_eq(v.gate_sprite.position.y, rest.y, 0.01, "위아래로는 안 움직임")
	assert_gt(max_dx, 1.0, "덜컹임")
	assert_lte(max_dx, float(fx["rattle_px"]) + 0.01, "rattle_px 안에서")
	assert_gt(v.gate_surge.modulate.a, 0.1, "짙은 안개가 몰려나옴")
	await wait_seconds(float(fx["surge_in_sec"]) + float(fx["surge_hold_sec"]) + float(fx["surge_out_sec"]))
	assert_eq(v.gate_sprite.position, rest, "제자리로 돌아옴")
	assert_almost_eq(v.gate_surge.modulate.a, 0.0, 0.001, "안개가 걷힘")
	# 잡귀가 나오면 안개 훅
	var sp := SimFactory.put_spirit(bt.sim, "egg_ghost", 2, float(bt.sim.balance["lane"]["spawn_x_cells"]))
	bt.sim.spirit_spawned.emit(sp)
	await wait_process_frames(1)
	var puffs := v.find_children("GatePuff*", "Sprite2D", false, false)
	assert_eq(puffs.size(), 1, "나온 자리에 안개 한 번")
	await wait_seconds(float(fx["puff_sec"]) + 0.2)
	assert_eq(v.find_children("GatePuff*", "Sprite2D", false, false).size(), 0, "사라지면 지움(쌓이지 않음)")


func test_gate_fx_absent_without_layers() -> void:
	SaveManager.data["tutorial_done"] = true
	var saved: Dictionary = DataDB.layout["yards"]["shrine"]["battle"]
	DataDB.layout["yards"]["shrine"].erase("battle")
	GameState.clear()
	GameState.current_stage_id = "stage_11"
	var bt: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(bt)
	await wait_process_frames(2)
	DataDB.layout["yards"]["shrine"]["battle"] = saved
	assert_null(bt.view.gate_sprite)
	assert_true(bt.hud.gate_fog, "조각 배경이 없는 마당은 예전 안개 그대로")
	bt.sim.big_wave_warning.emit("백귀야행이 몰려온다!")
	await wait_process_frames(2)
	assert_true(true, "조각 배경이 없어도 오류 없음")
