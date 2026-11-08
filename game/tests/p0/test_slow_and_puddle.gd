extends GutTest
## QA: slow_no_stack — 청사초롱 투사체는 감속을 걸고, 감속은 중첩되지 않으며 시간이 지나면 풀린다.
## QA: puddle_slows_attack — 물귀신은 지나간 칸에 물웅덩이를 남기고, 그 칸 수호물은 공격이 느려진다.

func _make() -> BattleSim:
	return SimFactory.make([], ["talisman_stand", "haetae", "cheongsachorong"])


func test_lantern_projectile_slows_spirit() -> void:
	var sim := _make()
	sim.talisman = 1000
	assert_true(sim.place("cheongsachorong", 2, 0))
	var s := SimFactory.put_spirit(sim, "egg_ghost", 2, 3.0)
	SimFactory.run_seconds(sim, 1.0)
	assert_lt(s.slow_factor, 1.0, "청사초롱에 맞으면 감속")
	assert_eq(s.slow_factor, sim.guardian_defs["cheongsachorong"]["abilities"][1]["factor"])


## 감속은 걷기만이 아니라 물기도 느리게 한다(장승을 오래 버티게 하는 것이 청사초롱의 몫). 2026-11-08
func test_slowed_spirit_bites_weaker() -> void:
	var sim := SimFactory.make([], ["jangseung"])
	sim.talisman = 1000
	assert_true(sim.place("jangseung", 2, 1))
	var wall := sim.guardian_at(2, 1)
	var s := SimFactory.put_spirit(sim, "egg_ghost", 2, wall.center_x() + 0.8)
	SimFactory.run_seconds(sim, 0.5)
	assert_true(s.attacking)
	var hp0 := wall.hp
	SimFactory.run_seconds(sim, 1.0)
	var normal := hp0 - wall.hp
	var factor: float = sim.guardian_defs["cheongsachorong"]["abilities"][1]["factor"]
	sim.apply_slow(s, factor, 10.0)
	hp0 = wall.hp
	SimFactory.run_seconds(sim, 1.0)
	assert_almost_eq(hp0 - wall.hp, normal * factor, 0.5, "감속되면 무는 피해도 그만큼 줄어듦")


func test_haetae_projectile_does_not_slow() -> void:
	var sim := _make()
	assert_true(sim.place("haetae", 1, 0))
	var s := SimFactory.put_spirit(sim, "egg_ghost", 1, 3.0)
	SimFactory.run_seconds(sim, 1.0)
	assert_lt(s.hp, s.max_hp, "맞긴 맞음")
	assert_eq(s.slow_factor, 1.0, "해태는 감속 없음")


func test_slow_no_stack() -> void:
	var sim := _make()
	var s := SimFactory.put_spirit(sim, "egg_ghost", 0, 8.0)
	sim.apply_slow(s, 0.5, 4.0)
	sim.apply_slow(s, 0.5, 4.0)
	assert_eq(s.slow_factor, 0.5, "두 번 맞아도 0.25가 아니라 0.5")
	SimFactory.run_seconds(sim, 2.0)
	sim.apply_slow(s, 0.5, 4.0)
	assert_almost_eq(s.slow_left, 4.0, 0.05, "새로 맞으면 시간만 다시 채움")


func test_slow_halves_speed_and_expires() -> void:
	var sim := _make()
	var normal := SimFactory.put_spirit(sim, "egg_ghost", 0, 8.0)
	var slowed := SimFactory.put_spirit(sim, "egg_ghost", 1, 8.0)
	sim.apply_slow(slowed, 0.5, 2.0)
	SimFactory.run_seconds(sim, 1.0)
	assert_almost_eq(8.0 - slowed.x, (8.0 - normal.x) * 0.5, 0.01, "이동 거리 절반")
	SimFactory.run_seconds(sim, 1.5)
	assert_eq(slowed.slow_factor, 1.0, "시간이 지나면 풀림")


func test_water_ghost_leaves_puddles_on_passed_cells() -> void:
	var sim := _make()
	var s := SimFactory.put_spirit(sim, "water_ghost", 3, 7.9)
	SimFactory.run_seconds(sim, 6.0)  # 약 1.2칸 이동
	assert_true(sim.puddles.has(Vector2i(3, 7)), "지나간 칸에 웅덩이")
	assert_true(sim.puddles.has(Vector2i(3, 6)), "들어선 칸에 웅덩이")
	assert_false(sim.puddles.has(Vector2i(2, 7)), "다른 줄은 없음")
	assert_true(s.alive)


func test_puddle_slows_attack() -> void:
	var sim := _make()
	sim.talisman = 1000
	assert_true(sim.place("haetae", 0, 0))
	sim.card_cooldowns["haetae"] = 0.0  # 테스트 준비: 재사용 대기 건너뛰기
	assert_true(sim.place("haetae", 1, 0))
	sim.add_puddle(1, 0, 999.0, 0.5)     # 1번 줄 해태만 웅덩이 위
	var shots := {0: 0, 1: 0}
	sim.projectile_fired.connect(func(p): shots[p.row] += 1)
	for row in [0, 1]:  # 같은 과녁: 멈춰 서 있고 웅덩이를 안 만드는 물귀신
		var target := SimFactory.put_spirit(sim, "water_ghost", row, 8.0)
		target.speed = 0.0
		target.abilities.clear()
	SimFactory.run_seconds(sim, 15.0)
	assert_gt(shots[0], 0)
	assert_almost_eq(float(shots[1]), shots[0] * 0.5, 1.0, "웅덩이 칸은 공격이 절반")


func test_puddle_expires() -> void:
	var sim := _make()
	var changes := []
	sim.puddle_changed.connect(func(r, c, on): changes.append([r, c, on]))
	sim.add_puddle(2, 4, 1.0, 0.5)
	SimFactory.run_seconds(sim, 1.2)
	assert_false(sim.puddles.has(Vector2i(2, 4)), "시간이 지나면 마름")
	assert_eq(changes, [[2, 4, true], [2, 4, false]])
