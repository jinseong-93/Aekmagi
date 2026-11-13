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


## QA: bar_skin_seamless — 카드바 바탕은 나무 들보·단청 띠 그림을 옆으로 되풀이하고(양 끝이 맞아 이음매 없음),
## 그림이 없으면 반투명 단색 + 금줄.
func test_card_bar_uses_wood_strip() -> void:
	var b := await _open("stage_02")
	var sb = b.hud.bar_panel.get_theme_stylebox("panel")
	assert_true(sb is StyleBoxTexture, "bar_wood.png가 있으면 나무 띠")
	assert_eq((sb as StyleBoxTexture).axis_stretch_horizontal, StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT, "늘이지 않고 되풀이")
	var img: Image = (sb as StyleBoxTexture).texture.get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var worst := 0.0
	for y in img.get_height():
		var a := img.get_pixel(0, y)
		var c := img.get_pixel(w - 1, y)
		worst = maxf(worst, maxf(absf(a.r - c.r), maxf(absf(a.g - c.g), absf(a.b - c.b))))
	assert_lt(worst, 0.1, "왼쪽 끝과 오른쪽 끝이 같아 이어 붙여도 이음매가 안 보임")


## QA: bar_boxes_wood_frame — 카드바의 부적 수 칸·빨리 감기·메뉴 버튼은 카드와 같은 나무 틀 + 틀 안 진한 바탕이고,
## 빨리 감기를 켜면 틀 안 바탕만 금빛이 되며, 틀 그림이 없으면 단색 상자다. (2026-11-10 "남은 곳도 하나씩 맞춰줘" ①)
func test_bar_boxes_use_card_frame() -> void:
	var b := await _open("stage_02")
	var hud: Hud = b.hud
	var card: CardView = hud.find_children("*", "CardView", true, false)[0]
	assert_eq((hud._talisman_box.get_theme_stylebox("panel") as StyleBoxTexture).texture, card._skin.texture, "부적 수 칸이 카드와 같은 틀 그림")
	for btn in [hud.menu_button, hud.fast_button]:
		assert_true(btn.get_theme_stylebox("normal") is StyleBoxTexture, "버튼도 나무 틀")
		assert_lt((btn.get_theme_stylebox("pressed") as StyleBoxTexture).modulate_color.r, 1.0, "누르면 어두워짐")
	for box in [hud._talisman_box, hud.menu_button, hud.fast_button]:
		var fill: Panel = box.get_child(0)
		assert_true(fill.get_theme_stylebox("panel") is StyleBoxFlat, "틀 안 진한 바탕이 맨 뒤")
		assert_gt(fill.position.x, 0.0)
		assert_true(Rect2(Vector2.ZERO, box.size).encloses(Rect2(fill.position, fill.size)), "바탕은 틀 안쪽에만")
		assert_eq(fill.mouse_filter, Control.MOUSE_FILTER_IGNORE, "바탕이 탭을 막지 않음")
	hud.set_fast(true)
	assert_eq((hud.fast_fill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, UiStyle.GOLD, "켜면 틀 안이 금빛")
	assert_true(hud.fast_button.get_theme_stylebox("normal") is StyleBoxTexture, "틀은 그대로")
	hud.set_fast(false)
	assert_eq((hud.fast_fill.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, Hud.BOX_DARK)


func test_bar_boxes_fallback_without_frame() -> void:
	var skin: Dictionary = DataDB.layout["card_skin"]
	var saved: String = skin["texture"]
	skin["texture"] = "res://assets/ui/__none__.png"
	var b := await _open("stage_02")
	skin["texture"] = saved
	assert_true(b.hud._talisman_box.get_theme_stylebox("panel") is StyleBoxFlat, "그림이 없으면 단색 상자(아트 규칙)")
	assert_true(b.hud.menu_button.get_theme_stylebox("normal") is StyleBoxFlat)
	assert_null(b.hud.fast_fill)
	b.hud.set_fast(true)
	assert_eq((b.hud.fast_button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color, UiStyle.GOLD)


## QA: drops_warn_before_vanish — 부적은 줍기에 넉넉한 시간 동안 남고, 사라지기 전 drop_warn_sec 동안 깜빡여 알린다.
## (2026-11-13 "게임이 불친절하다": 실제 7초면 사라지고 1초 남짓 전에야 깜빡였음)
func test_drops_last_long_and_blink_before_vanishing() -> void:
	var speed := float(DataDB.balance["game_speed"])
	var life := float(DataDB.balance["economy"]["drop_lifetime_sec"])
	var warn := float(DataDB.layout["drop_warn_sec"])
	assert_gte(life / speed, 10.0, "실제 시간으로 10초 넘게 남음")
	assert_gte(warn / speed, 3.0, "깜빡임은 실제 3초 넘게")
	assert_lt(warn, life * 0.5, "대부분의 시간은 또렷이 보임")
	assert_eq(BattleView.drop_alpha(warn + 0.1, 1.0, warn), 1.0, "아직 여유 있으면 또렷")
	var lo := 1.0
	var hi := 0.0
	for i in 40:
		var a := BattleView.drop_alpha(warn - 0.1, i * 0.05, warn)
		lo = minf(lo, a)
		hi = maxf(hi, a)
	assert_lt(lo, 0.6, "곧 사라질 땐 흐려졌다")
	assert_gt(hi, 0.9, "또렷해졌다 하며 깜빡임")
	assert_gt(lo, 0.2, "깜빡여도 안 보이진 않음(누를 수 있어야 함)")
	# 실제 판에서도 그 값으로 사라짐
	var sim := SimFactory.make([], ["talisman_stand"])
	sim.spawn_drop(BattleSim.DropKind.PRODUCED, 25, 1, 4.5)
	var d: BattleSim.Drop = sim.drops.back()
	assert_almost_eq(d.expire_time - d.land_time, life, 0.01)
