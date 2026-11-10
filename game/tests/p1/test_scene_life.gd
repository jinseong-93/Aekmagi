extends GutTest
## QA: scene_has_life — 전장이 정지 화면처럼 보이지 않게(2026-11-09 사용자: "… 좀 밋밋한느낌이야" → 화면 생기):
## 캐릭터 발밑 그림자, 마당마다 떠다니는 것(먼지·낙엽·반딧불), 화면 가장자리 비네트(탭을 막지 않음), 투사체 꼬리.

func _open(stage: String) -> Node2D:
	GameState.clear()
	GameState.current_stage_id = stage
	SaveManager.data["tutorial_done"] = true
	for e in ["jangseung", "honbul", "cheongsachorong", "water_ghost", "dokkaebi", "geuseundae", "eomnamu", "dueoksini", "chae", "yagwanggwi", "salt_jar", "bulgasari", "imugi"]:
		if not SaveManager.data["seen_intros"].has(e):
			SaveManager.data["seen_intros"].append(e)
	var b: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	return b


func after_each() -> void:
	SaveManager.load_save()
	GameState.clear()


func test_units_have_ground_shadow() -> void:
	var b := await _open("stage_01")
	b.sim.talisman = 500
	assert_true(b.sim.place("haetae", 2, 2))
	b.sim._spawn_spirit("egg_ghost", 1)
	await wait_process_frames(2)
	for v in b.view._units.get_children():
		if v is UnitView:
			assert_not_null(v._shadow, "그림자 있음")
			assert_gt(v._shadow.modulate.a, 0.0)
			assert_lt(v._shadow.get_index(), v._anim.get_index(), "그림자는 몸 뒤")


func test_each_yard_has_ambient_particles() -> void:
	for stage in ["stage_01", "stage_11"]:
		var b := await _open(stage)
		var air: Node = b.view.get_node("Ambient")
		var parts := air.find_children("*", "CPUParticles2D", true, false)
		assert_eq(parts.size(), b.view.yard["ambient"].size(), "%s 마당 공기" % stage)
		for p in parts:
			assert_true(p.emitting)
		b.free()


func test_vignette_does_not_block_taps() -> void:
	var b := await _open("stage_01")
	var vig: ColorRect = b.find_child("Vignette", true, false)
	assert_not_null(vig)
	assert_eq(vig.mouse_filter, Control.MOUSE_FILTER_IGNORE, "탭을 막지 않음")
	assert_lt(vig.get_index(), b.hud.get_index(), "HUD 아래")


func test_projectile_has_tail_but_bursts_do_not() -> void:
	var tailed := ProjectileView.baked(Color.ORANGE, 32.0, true)
	var round := ProjectileView.baked(Color.ORANGE, 32.0, false)
	assert_gt(tailed.get_width(), round.get_width() * 1.4, "날아가는 투사체는 꼬리만큼 길다")
