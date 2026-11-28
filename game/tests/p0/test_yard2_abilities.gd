extends GutTest
## 마당 2 능력(2026-11-09). QA:
## - thorns_hurt_biter: 엄나무를 무는 잡귀는 가시에 찔려 다친다(불 아님).
## - chae_stuns_once: 체를 처음 문 잡귀는 stun_sec 동안 꼼짝 못 하고(잡귀마다 한 번), 뛰어넘는 잡귀도 체에서 멈춘다.
## - salt_hurts_and_pushes: 소금 단지는 앞 range 안 같은 줄 잡귀를 다치게 하고 뒤로 민다.
## - fire_resist_and_devour: 불가사리는 해태 불꽃에 덜 다치고(소금은 그대로), 수호물을 먹으면 커진다.
## - steal_from_producer: 야광귀는 부적 걸개 칸을 지날 때 부적을 훔친다(칸마다 한 번).
## - lane_hop_moves_row: 이무기는 interval마다 옆 줄로 옮기고, 같은 시드면 같은 줄로 간다.


func _sim(cards: Array) -> BattleSim:
	var sim := SimFactory.make([], cards)
	sim.talisman = 5000
	return sim


func _ability(id: String, type: String, is_spirit: bool) -> Dictionary:
	var defs: Dictionary = DataDB.spirits if is_spirit else DataDB.guardians
	for a in defs[id]["abilities"]:
		if a["type"] == type:
			return a
	return {}


func test_thorns_hurt_biter() -> void:
	var sim := _sim(["eomnamu", "jangseung"])
	assert_true(sim.place("eomnamu", 2, 3))
	var g := sim.guardian_at(2, 3)
	var s := SimFactory.put_spirit(sim, "dueoksini", 2, g.center_x() + 0.8)
	var hp0 := s.hp
	SimFactory.run_seconds(sim, 2.0)
	assert_true(s.attacking)
	# 무는 힘 × reflect_ratio만큼 되돌려 받음(2026-11-27) — 세게 무는 두억시니가 약하게 무는 달걀귀신보다 크게 다침
	var ratio := float(_ability("eomnamu", "thorns", false)["reflect_ratio"])
	var dps := float(DataDB.spirits["dueoksini"]["attack_dps"]) * ratio
	assert_almost_eq(hp0 - s.hp, dps * 2.0, dps * 0.6, "무는 힘에 비례해 다침")
	var sim3 := _sim(["eomnamu"])
	assert_true(sim3.place("eomnamu", 2, 3))
	var e := SimFactory.put_spirit(sim3, "egg_ghost", 2, sim3.guardian_at(2, 3).center_x() + 0.8)
	SimFactory.run_seconds(sim3, 2.0)
	assert_lt(e.max_hp - e.hp, hp0 - s.hp, "약하게 무는 잡귀는 덜 다침")
	# 장승은 가시 없음
	var sim2 := _sim(["jangseung"])
	assert_true(sim2.place("jangseung", 2, 3))
	var s2 := SimFactory.put_spirit(sim2, "dueoksini", 2, 4.3)
	SimFactory.run_seconds(sim2, 2.0)
	assert_eq(s2.hp, s2.max_hp, "장승을 물면 안 다침")


func test_chae_stuns_once_and_stops_leapers() -> void:
	var sim := _sim(["chae"])
	assert_true(sim.place("chae", 1, 3))
	var s := SimFactory.put_spirit(sim, "yagwanggwi", 1, 5.0)
	var stun := float(_ability("chae", "count_stop", false)["stun_sec"])
	SimFactory.run_seconds(sim, 6.0)
	assert_gt(s.x, 3.0, "뛰어넘는 야광귀도 체에서 멈춤")
	var g := sim.guardian_at(1, 3)
	assert_not_null(g)
	# 구멍 세는 동안엔 체가 안 다침 → 다 세고 나서야 물기 시작
	var sim2 := _sim(["chae"])
	assert_true(sim2.place("chae", 2, 3))
	var e := SimFactory.put_spirit(sim2, "egg_ghost", 2, 4.25)
	SimFactory.run_seconds(sim2, 0.2)
	assert_gt(e.stun_left, 0.0, "처음 물면 꼼짝 못 함")
	var g2 := sim2.guardian_at(2, 3)
	var hp_mid := g2.hp
	SimFactory.run_seconds(sim2, stun - 0.5)
	assert_almost_eq(g2.hp, hp_mid, 0.01, "세는 동안엔 안 물음")
	SimFactory.run_seconds(sim2, 2.0)
	assert_lt(g2.hp, hp_mid, "다 센 뒤엔 물음")
	assert_eq(e.stun_left, 0.0, "한 번만 멈춤(다시 안 셈)")


func test_salt_hurts_and_pushes() -> void:
	var sim := _sim(["salt_jar"])
	assert_true(sim.place("salt_jar", 3, 2))
	var near := SimFactory.put_spirit(sim, "egg_ghost", 3, 3.4)
	var far := SimFactory.put_spirit(sim, "egg_ghost", 3, 7.0)
	var other := SimFactory.put_spirit(sim, "egg_ghost", 2, 3.4)
	var x0 := near.x
	sim.tick()
	var a := _ability("salt_jar", "salt", false)
	assert_almost_eq(near.max_hp - near.hp, float(a["damage"]), 0.01, "가까운 잡귀 다침")
	assert_gt(near.x, x0, "뒤로 밀림")
	assert_eq(far.hp, far.max_hp, "멀면 안 맞음")
	assert_eq(other.hp, other.max_hp, "다른 줄은 안 맞음")


func test_fire_resist_and_devour() -> void:
	var sim := _sim(["haetae", "salt_jar"])
	var b := SimFactory.put_spirit(sim, "bulgasari", 1, 6.0)
	var e := SimFactory.put_spirit(sim, "egg_ghost", 2, 6.0)
	assert_true(sim.place("haetae", 1, 0))
	sim.card_cooldowns["haetae"] = 0.0   # 같은 카드를 바로 한 번 더(대기 무시)
	assert_true(sim.place("haetae", 2, 0))
	SimFactory.run_seconds(sim, 3.0)
	var lost_b := b.max_hp - b.hp
	var lost_e := e.max_hp - e.hp
	assert_gt(lost_e, 0.0)
	var factor := float(_ability("bulgasari", "fire_resist", true)["factor"])
	assert_almost_eq(lost_b, lost_e * factor, lost_e * 0.15, "불꽃에 덜 다침")
	# 먹으면 커짐
	var sim2 := _sim(["talisman_stand"])
	assert_true(sim2.place("talisman_stand", 0, 3))
	var bb := SimFactory.put_spirit(sim2, "bulgasari", 0, 4.3)
	SimFactory.run_seconds(sim2, 20.0)
	assert_null(sim2.guardian_at(0, 3), "걸개를 먹음")
	assert_almost_eq(bb.size_factor, 1.0 + float(_ability("bulgasari", "devour", true)["step"]), 0.001, "커짐")
	assert_gt(bb.max_hp, float(DataDB.spirits["bulgasari"]["hp"]))


func test_steal_from_producer_once_per_cell() -> void:
	var sim := _sim(["talisman_stand", "haetae"])
	assert_true(sim.place("talisman_stand", 4, 1))
	assert_true(sim.place("haetae", 4, 3))
	sim.talisman = 100
	SimFactory.put_spirit(sim, "yagwanggwi", 4, 4.2)
	var stolen := []
	sim.talisman_stolen.connect(func(_s, amount, col): stolen.append([amount, col]))
	SimFactory.run_seconds(sim, 8.0)
	var amount := int(_ability("yagwanggwi", "steal", true)["amount"])
	assert_eq(stolen.size(), 1, "걸개 칸에서 한 번만")
	assert_eq(stolen[0], [amount, 1])


func test_lane_hop_moves_row_and_is_deterministic() -> void:
	var rows_seen := []
	for k in 2:
		var sim := _sim([])
		var s := SimFactory.put_spirit(sim, "imugi", 2, 8.0)
		var interval := float(_ability("imugi", "lane_hop", true)["interval_sec"])
		var path := []
		SimFactory.run_seconds(sim, interval * 0.5)   # 옮기는 순간을 피해 가운데에서 잼
		for i in 3:
			SimFactory.run_seconds(sim, interval)
			path.append(s.row)
		rows_seen.append(path)
		for i in path.size():
			var prev: int = 2 if i == 0 else path[i - 1]
			assert_eq(absi(path[i] - prev), 1, "옆 줄로 한 칸")
	assert_eq(rows_seen[0], rows_seen[1], "같은 시드면 같은 줄로")
