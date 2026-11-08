extends GutTest
## QA: lane_breach_loses — 잡귀가 담장에 닿으면 바로 패배(자동 비상 부적 없음, 2026-11-08).
## QA: amakki_sweeps_lane — 액막이는 고른 줄의 잡귀에게만 큰 피해(보통 잡귀는 사라짐), 판마다 정해진 횟수만.


func test_lane_breach_loses() -> void:
	var sim := SimFactory.make()
	var ended := []
	sim.battle_ended.connect(func(won, row): ended.append([won, row]))
	SimFactory.put_spirit(sim, "egg_ghost", 1, 0.001)
	sim.tick()
	assert_eq(sim.result, BattleSim.Result.LOST, "첫 도달에 패배")
	assert_eq(sim.breached_row, 1)
	assert_eq(ended, [[false, 1]])


func test_amakki_sweeps_only_chosen_lane() -> void:
	var sim := SimFactory.make()
	var charges := int(sim.balance["amakki"]["charges"])
	assert_eq(sim.amakki_left, charges, "판 시작 = 데이터의 횟수")
	var used := []
	sim.amakki_used.connect(func(r): used.append(r))
	var a := SimFactory.put_spirit(sim, "egg_ghost", 2, 3.0)
	var b := SimFactory.put_spirit(sim, "water_ghost", 2, 7.0)
	var other := SimFactory.put_spirit(sim, "egg_ghost", 4, 3.0)
	assert_true(sim.use_amakki(2))
	assert_eq(used, [2])
	assert_false(a.alive, "같은 줄 잡귀 사라짐")
	assert_false(b.alive, "같은 줄 물귀신도")
	assert_true(other.alive, "다른 줄은 그대로")
	assert_eq(sim.amakki_left, charges - 1)


func test_amakki_limited_and_boss_survives() -> void:
	var sim := SimFactory.make()
	var boss := SimFactory.put_spirit(sim, "geuseundae", 0, 6.0)
	for i in sim.amakki_left:
		assert_true(sim.use_amakki(3), "%d번째는 쓸 수 있음" % (i + 1))
	assert_false(sim.use_amakki(3), "다 쓰면 못 씀")
	assert_eq(sim.amakki_left, 0)
	var sim2 := SimFactory.make()
	var boss2 := SimFactory.put_spirit(sim2, "geuseundae", 0, 6.0)
	var hp := boss2.hp
	sim2.use_amakki(0)
	assert_true(boss2.alive, "우두머리는 한 번에 안 사라짐")
	assert_almost_eq(boss2.hp, hp - float(sim2.balance["amakki"]["damage"]), 0.01, "정해진 피해만큼")
	assert_true(boss.alive)
