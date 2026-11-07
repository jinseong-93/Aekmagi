extends GutTest
## QA: remove_guardian_no_refund — 거두면 칸이 비고 부적은 돌려받지 않으며, 막혀 있던 잡귀는 다시 걷는다.


func test_remove_guardian_no_refund() -> void:
	var sim := SimFactory.make()
	assert_true(sim.place("haetae", 2, 4))
	var after_place := sim.talisman
	var removed := []
	sim.guardian_removed.connect(func(g): removed.append(g.def_id))
	assert_true(sim.remove_guardian(2, 4), "거두기 성공")
	assert_null(sim.guardian_at(2, 4), "칸이 빔")
	assert_eq(sim.talisman, after_place, "환불 없음")
	assert_eq(removed, ["haetae"])
	assert_false(sim.remove_guardian(2, 4), "빈 칸은 거둘 수 없음")


func test_spirit_walks_on_after_blocker_removed() -> void:
	var sim := SimFactory.make()
	assert_true(sim.place("talisman_stand", 1, 3))
	var s := SimFactory.put_spirit(sim, "egg_ghost", 1, 3.5 + 0.3)
	SimFactory.run_seconds(sim, 0.5)
	assert_true(s.attacking, "막혀서 공격 중")
	sim.remove_guardian(1, 3)
	var x := s.x
	SimFactory.run_seconds(sim, 1.0)
	assert_false(s.attacking)
	assert_lt(s.x, x, "다시 걸어감")


func test_cell_reusable_after_remove() -> void:
	var sim := SimFactory.make()
	sim.talisman = 1000
	assert_true(sim.place("talisman_stand", 0, 0))
	sim.remove_guardian(0, 0)
	SimFactory.run_seconds(sim, sim.guardian_defs["talisman_stand"]["cooldown_sec"] + 0.1)
	assert_true(sim.place("talisman_stand", 0, 0), "빈 칸에 다시 배치")
