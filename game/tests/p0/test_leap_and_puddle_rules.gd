extends GutTest
## QA: honbul_leaps_except_wall — 혼불은 공격하는 수호물을 뛰어넘고 장승(blocks_leap)에서만 멈춘다. 다른 잡귀는 못 넘는다.
## QA: slowed_water_ghost_no_puddle — 감속된 물귀신은 웅덩이를 못 남긴다.

func _make() -> BattleSim:
	var sim := SimFactory.make([], ["talisman_stand", "haetae", "jangseung", "cheongsachorong"])
	sim.talisman = 2000
	return sim


func test_honbul_leaps_over_shooter() -> void:
	var sim := _make()
	assert_true(sim.place("haetae", 2, 3))
	sim.guardian_at(2, 3).abilities.clear()  # 쏘지 않게(통과만 보려고)
	var h := SimFactory.put_spirit(sim, "honbul", 2, 4.4)
	SimFactory.run_seconds(sim, 6.0)
	assert_lt(h.x, 3.0, "해태를 넘어 지나감")
	assert_eq(sim.guardian_at(2, 3).hp, sim.guardian_at(2, 3).max_hp, "먹지 않고 넘어감")


func test_honbul_stops_at_jangseung() -> void:
	var sim := _make()
	assert_true(sim.place("jangseung", 1, 3))
	var h := SimFactory.put_spirit(sim, "honbul", 1, 4.4)
	SimFactory.run_seconds(sim, 6.0)
	assert_true(h.attacking, "장승 앞에서 멈춰 공격")
	assert_gt(h.x, 3.5, "장승을 못 넘음")


func test_egg_ghost_does_not_leap() -> void:
	var sim := _make()
	assert_true(sim.place("talisman_stand", 0, 3))
	var e := SimFactory.put_spirit(sim, "egg_ghost", 0, 4.2)
	SimFactory.run_seconds(sim, 6.0)
	assert_true(e.attacking, "달걀귀신은 못 넘고 먹음")


func test_slowed_water_ghost_no_puddle() -> void:
	var sim := _make()
	var w := SimFactory.put_spirit(sim, "water_ghost", 3, 7.9)
	sim.apply_slow(w, 0.5, 999.0)
	SimFactory.run_seconds(sim, 8.0)  # 감속 0.1칸/초 → 7.9에서 7.1까지, 칸 6~7을 지남
	assert_eq(sim.puddles.size(), 0, "감속 중엔 웅덩이 없음")
	w.slow_factor = 1.0
	w.slow_left = 0.0
	SimFactory.run_seconds(sim, 6.0)
	assert_gt(sim.puddles.size(), 0, "감속이 풀리면 다시 남김")
