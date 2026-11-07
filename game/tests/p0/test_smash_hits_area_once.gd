extends GutTest
## QA: smash_hits_area_once — 도깨비는 준비 시간 뒤 주변 3×3의 잡귀만 한 번 강타하고 떠난다.

func _make() -> BattleSim:
	var sim := SimFactory.make([], ["talisman_stand", "haetae", "dokkaebi"])
	sim.talisman = 1000
	return sim


func _smash() -> Dictionary:
	return DataLoader.load_all()["guardians"]["dokkaebi"]["abilities"][0]


func test_smash_hits_area_once() -> void:
	var sim := _make()
	var inside := [
		SimFactory.put_spirit(sim, "water_ghost", 2, 5.5),  # 같은 칸
		SimFactory.put_spirit(sim, "egg_ghost", 1, 6.5),    # 오른쪽 위
		SimFactory.put_spirit(sim, "egg_ghost", 3, 4.2),    # 왼쪽 아래
	]
	var outside := [
		SimFactory.put_spirit(sim, "egg_ghost", 0, 5.5),    # 두 줄 위
		SimFactory.put_spirit(sim, "egg_ghost", 2, 7.6),    # 두 칸 오른쪽
	]
	for s in inside + outside:
		s.speed = 0.0
		s.abilities.clear()
	assert_true(sim.place("dokkaebi", 2, 5))
	var g := sim.guardian_at(2, 5)
	SimFactory.run_seconds(sim, float(_smash()["windup_sec"]) * 0.5)
	assert_eq(inside[0].hp, inside[0].max_hp, "준비 중엔 아직 안 침")
	SimFactory.run_seconds(sim, float(_smash()["windup_sec"]))
	for s in inside:
		assert_false(s.alive, "3×3 안의 잡귀는 한 방에 퇴치(%s)" % s.def_id)
	for s in outside:
		assert_eq(s.hp, s.max_hp, "3×3 밖은 멀쩡")
	assert_false(g.alive, "한 번 치고 떠남")
	assert_null(sim.guardian_at(2, 5), "칸이 빔")


func test_smash_does_not_repeat() -> void:
	var sim := _make()
	var count := [0]
	sim.smashed.connect(func(_r, _c, _rad): count[0] += 1)
	assert_true(sim.place("dokkaebi", 0, 0))
	SimFactory.run_seconds(sim, 10.0)
	assert_eq(count[0], 1, "잡귀가 없어도 한 번만 치고 떠남")


func test_repeat_mode_from_data() -> void:
	var defs := DataLoader.load_all()
	defs["guardians"]["dokkaebi"]["abilities"][0]["repeat_sec"] = 3.0
	var stage := {"id": "stage_test", "name": "t", "seed": 1, "cards": ["dokkaebi"], "big_waves": [],
		"spawns": [{"time": 99999.0, "lane": 0, "spirit": "egg_ghost"}]}
	var sim := BattleSim.new(defs, stage)
	sim.talisman = 1000
	var count := [0]
	sim.smashed.connect(func(_r, _c, _rad): count[0] += 1)
	assert_true(sim.place("dokkaebi", 2, 4))
	SimFactory.run_seconds(sim, 5.0)
	assert_eq(count[0], 0, "반복형은 범위에 잡귀가 없으면 안 침")
	var s := SimFactory.put_spirit(sim, "water_ghost", 2, 5.0)
	s.speed = 0.0
	s.hp = 1e9
	s.abilities.clear()
	SimFactory.run_seconds(sim, 8.0)
	assert_gt(count[0], 1, "반복형은 여러 번 침")
	assert_not_null(sim.guardian_at(2, 4), "반복형은 남아 있음")


func test_eaten_during_windup_does_not_smash() -> void:
	var sim := _make()
	var count := [0]
	sim.smashed.connect(func(_r, _c, _rad): count[0] += 1)
	assert_true(sim.place("dokkaebi", 1, 3))
	sim.guardian_at(1, 3).hp = 0.01
	var s := SimFactory.put_spirit(sim, "egg_ghost", 1, 3.6)
	s.abilities.clear()
	SimFactory.run_seconds(sim, 2.0)
	assert_eq(count[0], 0, "준비 중에 먹히면 못 침")
