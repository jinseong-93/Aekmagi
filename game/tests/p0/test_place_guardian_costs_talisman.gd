extends GutTest
## QA: place_guardian_costs_talisman — 배치하면 비용만큼 부적이 줄고, 부족하면 배치되지 않는다.


func test_place_guardian_costs_talisman() -> void:
	var sim := SimFactory.make()
	var cost := int(sim.guardian_defs["haetae"]["cost"])
	var before := sim.talisman
	assert_true(sim.place("haetae", 2, 3), "배치 성공")
	assert_eq(sim.talisman, before - cost, "비용만큼 감소")
	assert_not_null(sim.guardian_at(2, 3))


func test_not_enough_talisman_blocks_place() -> void:
	var sim := SimFactory.make()
	sim.talisman = int(sim.guardian_defs["haetae"]["cost"]) - 1
	assert_eq(sim.can_place("haetae", 0, 0), BattleSim.PlaceError.NOT_ENOUGH_TALISMAN)
	assert_false(sim.place("haetae", 0, 0))
	assert_eq(sim.talisman, int(sim.guardian_defs["haetae"]["cost"]) - 1, "부적 그대로")
	assert_null(sim.guardian_at(0, 0))


func test_occupied_and_cooldown_block_place() -> void:
	var sim := SimFactory.make()
	sim.talisman = 1000
	assert_true(sim.place("talisman_stand", 1, 1))
	assert_eq(sim.can_place("haetae", 1, 1), BattleSim.PlaceError.OCCUPIED)
	assert_eq(sim.can_place("talisman_stand", 1, 2), BattleSim.PlaceError.COOLDOWN, "재사용 대기")
	SimFactory.run_seconds(sim, sim.guardian_defs["talisman_stand"]["cooldown_sec"] + 0.1)
	assert_true(sim.place("talisman_stand", 1, 2), "대기 끝나면 다시 가능")


func test_collect_drop_adds_talisman() -> void:
	var sim := SimFactory.make()
	sim.spawn_drop(BattleSim.DropKind.SKY, 25, 0, 0.5)
	var d: BattleSim.Drop = sim.drops[0]
	var before := sim.talisman
	assert_true(sim.collect_drop(d.uid))
	assert_eq(sim.talisman, before + 25)
	assert_false(sim.collect_drop(d.uid), "두 번 주울 수 없음")
