extends GutTest
## QA: spirit_attacks_guardian — 잡귀는 수호물 앞에서 멈추고 초당 피해를 준다.


func test_spirit_attacks_guardian() -> void:
	var sim := SimFactory.make()
	assert_true(sim.place("talisman_stand", 2, 3))
	var g := sim.guardian_at(2, 3)
	var s := SimFactory.put_spirit(sim, "egg_ghost", 2, g.center_x() + 2.0)
	SimFactory.run_seconds(sim, 8.0)  # 걸어와서 붙을 시간(1.2칸 ÷ 0.2칸/초 = 6초) — 길면 수호물이 먼저 부서짐
	assert_true(s.attacking, "수호물 앞에서 공격 중")
	var x_at_contact := s.x
	var hp_before := g.hp
	SimFactory.run_seconds(sim, 1.0)
	assert_almost_eq(s.x, x_at_contact, 0.0001, "공격 중엔 멈춤")
	assert_almost_eq(hp_before - g.hp, float(sim.spirit_defs["egg_ghost"]["attack_dps"]), 0.5, "초당 피해")


func test_guardian_destroyed_frees_cell_and_spirit_moves_on() -> void:
	var sim := SimFactory.make()
	assert_true(sim.place("talisman_stand", 0, 4))
	var g := sim.guardian_at(0, 4)
	var s := SimFactory.put_spirit(sim, "egg_ghost", 0, g.center_x() + 0.3)
	g.hp = 5.0
	SimFactory.run_seconds(sim, 1.0)
	assert_false(g.alive, "수호물 파괴")
	assert_null(sim.guardian_at(0, 4), "칸 비워짐")
	SimFactory.run_seconds(sim, 1.0)
	assert_false(s.attacking, "다시 걸어감")
	assert_lt(s.x, g.center_x() + 0.3)
