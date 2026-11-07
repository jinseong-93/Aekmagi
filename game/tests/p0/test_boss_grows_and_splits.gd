extends GutTest
## QA: boss_grows_and_splits — 그슨대는 시간이 지날수록 크기·최대 체력·공격력이 커지고(상한 있음),
## 체력이 절반 이하가 되면(한 방에 죽을 피해여도) 사라지며 작은 그림자 4개로 갈라진다.

func _grow() -> Dictionary:
	return DataLoader.load_all()["spirits"]["geuseundae"]["abilities"][0]


func test_boss_grows_over_time_with_cap() -> void:
	var sim := SimFactory.make()
	var b := SimFactory.put_spirit(sim, "geuseundae", 2, 9.0)
	b.speed = 0.0
	var hp0 := b.hp
	var dps0 := b.dps
	SimFactory.run_seconds(sim, 30.0)
	var f := 1.0 + float(_grow()["rate_per_sec"]) * 30.0
	assert_almost_eq(b.size_factor, f, 0.02, "30초 뒤 커진 배수")
	assert_almost_eq(b.max_hp, hp0 * f, 2.0, "최대 체력도 같은 배수")
	assert_almost_eq(b.hp, hp0 * f, 2.0, "늘어난 만큼 지금 체력도 늘어남")
	assert_almost_eq(b.dps, dps0 * f, 0.1, "공격력도 같은 배수")
	SimFactory.run_seconds(sim, 400.0)
	assert_almost_eq(b.size_factor, float(_grow()["max_factor"]), 0.001, "상한에서 멈춤")


func test_boss_grows_while_eating() -> void:
	var sim := SimFactory.make()
	sim.talisman = 1000
	assert_true(sim.place("talisman_stand", 2, 4))
	sim.guardian_at(2, 4).hp = 1e9
	var b := SimFactory.put_spirit(sim, "geuseundae", 2, 4.9)
	SimFactory.run_seconds(sim, 10.0)
	assert_true(b.attacking, "먹는 중")
	assert_gt(b.size_factor, 1.0, "먹는 중에도 커짐")


func test_boss_splits_at_half_hp() -> void:
	var sim := SimFactory.make()
	var b := SimFactory.put_spirit(sim, "geuseundae", 2, 6.0)
	b.speed = 0.0
	var split := []
	sim.spirit_split.connect(func(s): split.append(s.def_id))
	sim._damage_spirit(b, b.max_hp * 0.4)
	assert_true(b.alive, "40% 피해로는 아직")
	sim._damage_spirit(b, b.max_hp * 0.15)
	assert_false(b.alive, "절반 아래로 가면 사라짐")
	assert_eq(split, ["geuseundae"])
	var smalls := sim.spirits.filter(func(s): return s.def_id == "shadow_small")
	assert_eq(smalls.size(), 4, "작은 그림자 4개")
	var rows := smalls.map(func(s): return s.row)
	rows.sort()
	assert_eq(rows, [1, 2, 2, 3], "같은 줄 둘 + 위·아래 하나씩")
	assert_eq(sim.spirits_defeated, 0, "분열은 퇴치로 세지 않음")
	assert_eq(sim.spirits_total_known(), sim.spawns_total() + 4, "전체 수에 분열한 4마리 포함")


func test_boss_splits_even_from_one_huge_hit() -> void:
	var sim := SimFactory.make()
	var b := SimFactory.put_spirit(sim, "geuseundae", 0, 6.0)
	sim._damage_spirit(b, b.max_hp * 5.0)
	var smalls := sim.spirits.filter(func(s): return s.def_id == "shadow_small")
	assert_eq(smalls.size(), 4, "한 방에 죽을 피해여도 먼저 갈라짐")
	for s in smalls:
		assert_between(s.row, 0, sim.rows - 1, "맨 윗줄 보스도 줄 밖으로 안 나감")


func test_battle_ends_only_after_split_children_die() -> void:
	var sim := SimFactory.make([{"time": 0.0, "lane": 2, "spirit": "geuseundae"}])
	sim.tick()
	var b: BattleSim.Spirit = sim.spirits[0]
	sim._damage_spirit(b, b.max_hp * 0.6)
	sim.tick()
	assert_eq(sim.result, BattleSim.Result.PLAYING, "작은 그림자가 남았으니 아직 승리 아님")
	for s in sim.spirits.duplicate():
		sim._damage_spirit(s, 1e9)
	sim.tick()
	assert_eq(sim.result, BattleSim.Result.WON)
	assert_eq(sim.spirits_defeated, 4)
