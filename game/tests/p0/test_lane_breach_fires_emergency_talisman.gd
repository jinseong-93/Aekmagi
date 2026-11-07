extends GutTest
## QA: lane_breach_fires_emergency_talisman — 담장 도달 시 비상 부적 1회 발동, 두 번째는 패배.


func test_lane_breach_fires_emergency_talisman() -> void:
	var sim := SimFactory.make()
	var fired_rows := []
	sim.emergency_fired.connect(func(r): fired_rows.append(r))
	var first := SimFactory.put_spirit(sim, "egg_ghost", 1, 0.001)
	var same_lane := SimFactory.put_spirit(sim, "egg_ghost", 1, 6.0)
	var other_lane := SimFactory.put_spirit(sim, "egg_ghost", 3, 6.0)
	sim.tick()
	assert_eq(fired_rows, [1], "1번 줄 비상 부적 발동")
	assert_false(first.alive, "도달한 잡귀 정리")
	assert_false(same_lane.alive, "같은 줄 잡귀도 정리")
	assert_true(other_lane.alive, "다른 줄은 그대로")
	assert_eq(sim.result, BattleSim.Result.PLAYING, "아직 패배 아님")

	var ended := []
	sim.battle_ended.connect(func(won, row): ended.append([won, row]))
	SimFactory.put_spirit(sim, "egg_ghost", 1, 0.001)
	sim.tick()
	assert_eq(sim.result, BattleSim.Result.LOST, "두 번째 도달은 패배")
	assert_eq(sim.breached_row, 1)
	assert_eq(ended, [[false, 1]])
