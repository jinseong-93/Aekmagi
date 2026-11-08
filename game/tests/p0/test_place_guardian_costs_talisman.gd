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
	sim.spawn_drop(BattleSim.DropKind.PRODUCED, 25, 0, 0.5)
	var d: BattleSim.Drop = sim.drops[0]
	var before := sim.talisman
	assert_true(sim.collect_drop(d.uid))
	assert_eq(sim.talisman, before + 25)
	assert_false(sim.collect_drop(d.uid), "두 번 주울 수 없음")


# 2026-11-07 9스테이지에서 판이 안 끝나던 실수를 잡는 테스트:
# 잡귀가 들어와 있는 칸에 공격수를 놓으면, 공격수는 자기 칸 안쪽 잡귀를 못 맞히고 먹히기만 했다.
func test_cannot_place_on_cell_with_spirit() -> void:
	var sim := SimFactory.make()
	sim.talisman = 1000
	SimFactory.put_spirit(sim, "water_ghost", 1, 1.05)
	assert_eq(sim.can_place("haetae", 1, 1), BattleSim.PlaceError.SPIRIT_IN_CELL)
	assert_false(sim.place("haetae", 1, 1), "잡귀가 들어와 있는 칸엔 못 놓음")
	assert_true(sim.place("haetae", 1, 2), "옆 칸은 됨")
	assert_eq(sim.can_place("talisman_stand", 0, 1), BattleSim.PlaceError.OK, "다른 줄은 됨")


func test_dokkaebi_can_drop_on_spirits() -> void:
	var sim := SimFactory.make([], ["talisman_stand", "haetae", "dokkaebi"])
	sim.talisman = 1000
	SimFactory.put_spirit(sim, "egg_ghost", 2, 5.5)
	assert_eq(sim.can_place("dokkaebi", 2, 5), BattleSim.PlaceError.OK, "도깨비는 무더기 위에 떨어뜨릴 수 있음(데이터 can_place_on_spirit)")
