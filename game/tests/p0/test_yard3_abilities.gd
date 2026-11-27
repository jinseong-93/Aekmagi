extends GutTest
## 마당 3 능력(2026-11-26 사용자: "능력이랑 데이터부터 진행해주고 현재 기준으로 마당3도 구현해줘"). QA yard3_abilities:
## - 구미호는 둔갑한 동안 안 맞고(해태가 쏘지 않음) 수호물을 그냥 지나쳐 담장으로 가며, 방상시가 있는 줄에선 드러나 막히고 맞는다.
## - 화마는 두 칸 앞 수호물에 멀리서 불을 뿜어(제자리) 태우고, 해태 불꽃에 덜 다치며, 드므 앞 네 칸 안에선 되풀이해 놀라 멈추고 드므는 불에 안 탄다.
## - 역신에게 물린 수호물은 병에 걸려 공격이 느려지고 옆 칸으로 번지며, 처용탈 둘레에선 안 걸리고 낫고, 역신은 처용탈 앞에서 물러난다.
## - 지하국 대적은 위·아래 줄 수호물도 물고, 체력이 줄 때마다 머리가 떨어지며 빨라진다.


func _sim(cards: Array) -> BattleSim:
	var sim := SimFactory.make([], cards)
	sim.talisman = 5000
	return sim


## 대기 시간 없이 놓기(같은 카드를 여러 번 놓는 준비용)
func _put(sim: BattleSim, card: String, r: int, c: int) -> bool:
	sim.card_cooldowns[card] = 0.0
	return sim.place(card, r, c)


func _ab(id: String, type: String) -> Dictionary:
	var def: Dictionary = DataDB.spirits[id] if DataDB.spirits.has(id) else DataDB.guardians[id]
	for a in def["abilities"]:
		if a["type"] == type:
			return a
	return {}


func test_gumiho_hidden_until_revealed() -> void:
	var sim := _sim(["haetae", "bangsangsi", "jangseung"])
	assert_true(_put(sim, "haetae", 1, 1))
	var k := SimFactory.put_spirit(sim, "gumiho", 1, 6.0)
	SimFactory.put_spirit(sim, "egg_ghost", 4, 9.0)   # 판이 바로 끝나지 않게
	assert_true(k.hidden, "나올 때부터 둔갑")
	SimFactory.run_seconds(sim, 3.0)
	assert_eq(k.hp, k.max_hp, "둔갑 중엔 해태가 못 맞힘")
	assert_true(sim.projectiles.is_empty(), "쏘지도 않음")
	# 방상시가 같은 줄에 오면 드러남 → 맞음
	assert_true(_put(sim, "bangsangsi", 1, 2))
	SimFactory.run_seconds(sim, 0.1)
	assert_false(k.hidden, "방상시가 드러냄")
	SimFactory.run_seconds(sim, 3.0)
	assert_lt(k.hp, k.max_hp, "드러나면 맞음")
	# 둔갑한 채로는 벽(장승)도 그냥 지나쳐 담장으로 감(2026-11-26) — 방상시가 같은 줄 뒤에 있으면 드러나 막힘
	var sim2 := _sim(["jangseung", "bangsangsi"])
	assert_true(_put(sim2, "jangseung", 3, 3))
	SimFactory.put_spirit(sim2, "egg_ghost", 0, 9.0)
	var k2 := SimFactory.put_spirit(sim2, "gumiho", 3, 4.6)
	var wall := sim2.guardian_at(3, 3)
	SimFactory.run_seconds(sim2, 6.0)
	assert_true(k2.hidden, "둔갑 그대로")
	assert_false(k2.attacking, "벽을 물지 않음")
	assert_lt(k2.x, wall.center_x(), "벽을 지나침")
	assert_eq(wall.hp, wall.max_hp, "벽은 멀쩡")
	assert_false(sim2.is_leaping(k2), "뛰어넘지 않고 걸어서 지나감(화면)")
	var sim3 := _sim(["jangseung", "bangsangsi"])
	assert_true(_put(sim3, "jangseung", 3, 3))
	assert_true(_put(sim3, "bangsangsi", 3, 1))
	SimFactory.put_spirit(sim3, "egg_ghost", 0, 9.0)
	var k3 := SimFactory.put_spirit(sim3, "gumiho", 3, 6.0)
	SimFactory.run_seconds(sim3, 0.2)
	assert_false(k3.hidden, "방상시 줄에선 나오자마자 드러남")
	SimFactory.run_seconds(sim3, 8.0)
	assert_true(k3.attacking and k3.x > sim3.guardian_at(3, 3).center_x(), "드러나면 벽에 막혀 물음")
	# 방상시는 위아래 row_span줄까지 꿰뚫음(2026-11-27) — 두 줄 떨어진 줄은 못 봄
	var span := int(DataDB.guardians["bangsangsi"]["abilities"][0]["row_span"])
	var sim4 := _sim(["bangsangsi"])
	assert_true(_put(sim4, "bangsangsi", 2, 1))
	SimFactory.put_spirit(sim4, "egg_ghost", 0, 9.5)
	var near := SimFactory.put_spirit(sim4, "gumiho", 2 + span, 7.0)
	var far := SimFactory.put_spirit(sim4, "gumiho", 2 - span - 1, 7.0)
	SimFactory.run_seconds(sim4, 0.2)
	assert_false(near.hidden, "옆 줄 구미호도 드러남")
	assert_true(far.hidden, "더 먼 줄은 그대로 둔갑")


func test_hwama_breathes_from_range_and_deumeu_scares() -> void:
	var sim := _sim(["haetae", "jangseung"])
	assert_true(_put(sim, "jangseung", 2, 3))
	var f := SimFactory.put_spirit(sim, "hwama", 2, 6.2)
	var g := sim.guardian_at(2, 3)
	var rng := float(_ab("hwama", "fire_breath")["range_cells"])
	SimFactory.run_seconds(sim, 6.0)
	var stop_x := f.x
	assert_gt(stop_x, g.center_x() + rng - 0.2, "두 칸 앞에서 멈춤")
	assert_lt(g.hp, g.max_hp, "멀리서 불로 태움")
	assert_true(f.attacking)
	SimFactory.run_seconds(sim, 2.0)
	assert_almost_eq(f.x, stop_x, 0.001, "불 뿜는 동안 제자리")
	# 해태 불꽃에 덜 다침
	var factor := float(_ab("hwama", "fire_resist")["factor"])
	var dmg := 0.0
	for ab in f.abilities:
		dmg = ab.damage_factor("fire") if ab.damage_factor("fire") < 1.0 else dmg
	assert_almost_eq(dmg, factor, 0.001)
	# 드므: 앞 range 칸 안의 화마는 놀라 멈추고, 범위 안에 있는 동안 repeat초마다 다시 놀람. 불에 안 탐
	var mirror := _ab("deumeu", "mirror")
	var sim2 := _sim(["deumeu", "jangseung"])
	assert_true(_put(sim2, "deumeu", 2, 3))
	var d := sim2.guardian_at(2, 3)
	var f2 := SimFactory.put_spirit(sim2, "hwama", 2, d.center_x() + float(mirror["range_cells"]) - 0.1)
	SimFactory.run_seconds(sim2, 0.2)
	assert_gt(f2.stun_left, 0.0, "물에 비친 얼굴에 놀람")
	SimFactory.run_seconds(sim2, float(mirror["stun_sec"]) + 0.1)
	assert_eq(f2.stun_left, 0.0, "놀람이 풀림")
	SimFactory.run_seconds(sim2, float(mirror["repeat_sec"]) - float(mirror["stun_sec"]))
	assert_gt(f2.stun_left, 0.0, "범위 안에 있으면 다시 놀람")
	assert_true(d.alive)
	var bitten_only := d.max_hp - d.hp
	assert_lte(bitten_only, float(DataDB.spirits["hwama"]["attack_dps"]) * float(mirror["repeat_sec"]) * 2.0, "불에는 안 탐(문 만큼만)")
	# 벽(장승) 두 칸 앞에서 불 뿜는 화마에게도 벽 바로 뒤 드므가 닿음(전엔 2.5칸이라 안 닿았음)
	var sim3 := _sim(["deumeu", "jangseung"])
	assert_true(_put(sim3, "jangseung", 2, 4))
	assert_true(_put(sim3, "deumeu", 2, 3))
	SimFactory.put_spirit(sim3, "egg_ghost", 0, 9.0)
	var f3 := SimFactory.put_spirit(sim3, "hwama", 2, 9.0)
	var scared := [0]
	sim3.mirror_scared.connect(func(_s, _g, _t): scared[0] += 1)
	SimFactory.run_seconds(sim3, 40.0)
	assert_gte(scared[0], 2, "벽 앞에서 불 뿜는 화마도 되풀이해 놀람")


func test_yeoksin_sickness_spreads_and_ward_cures() -> void:
	var sim := _sim(["haetae", "jangseung"])
	assert_true(_put(sim, "jangseung", 2, 3))
	assert_true(_put(sim, "haetae", 2, 2))
	assert_true(_put(sim, "haetae", 1, 3))
	var w := sim.guardian_at(2, 3)
	SimFactory.put_spirit(sim, "yeoksin", 2, 4.25)
	SimFactory.run_seconds(sim, 0.5)
	assert_gt(w.sick_left, 0.0, "물린 수호물이 병듦")
	assert_lt(sim.attack_speed_factor(w), 1.0, "아프면 공격이 느려짐")
	SimFactory.run_seconds(sim, float(DataDB.balance["sickness"]["spread_sec"]) + 0.2)
	assert_gt(sim.guardian_at(2, 2).sick_left, 0.0, "옆 칸으로 번짐")
	assert_gt(sim.guardian_at(1, 3).sick_left, 0.0, "위 칸으로도")
	# 처용탈 둘레: 안 걸리고, 걸린 것도 나음
	var sim2 := _sim(["haetae", "cheoyong", "jangseung"])
	assert_true(_put(sim2, "jangseung", 2, 4))
	assert_true(_put(sim2, "cheoyong", 1, 3))
	var w2 := sim2.guardian_at(2, 4)
	SimFactory.put_spirit(sim2, "yeoksin", 2, 5.25)
	SimFactory.run_seconds(sim2, 1.0)
	assert_eq(w2.sick_left, 0.0, "처용탈 둘레는 안 걸림")
	# 역신이 처용탈을 물면 물러남
	var sim3 := _sim(["cheoyong"])
	assert_true(_put(sim3, "cheoyong", 0, 3))
	var y := SimFactory.put_spirit(sim3, "yeoksin", 0, 4.25)
	SimFactory.run_seconds(sim3, 0.3)
	assert_gt(y.x, 4.25 + float(_ab("cheoyong", "ward")["knockback_cells"]) * 0.8, "처용탈 앞에서 뒤로 물러남")
	assert_gt(y.stun_left, 0.0)


func test_daejeok_bites_three_lanes_and_sheds_heads() -> void:
	var sim := _sim(["jangseung"])
	for r in [1, 2, 3]:
		assert_true(_put(sim, "jangseung", r, 3))
	var j := SimFactory.put_spirit(sim, "daejeok", 2, 4.25)
	SimFactory.run_seconds(sim, 2.0)
	assert_lt(sim.guardian_at(2, 3).hp, sim.guardian_at(2, 3).max_hp, "자기 줄 물기")
	assert_lt(sim.guardian_at(1, 3).hp, sim.guardian_at(1, 3).max_hp, "위 줄도 물기")
	assert_lt(sim.guardian_at(3, 3).hp, sim.guardian_at(3, 3).max_hp, "아래 줄도 물기")
	var speed0 := j.speed
	var shed := []
	sim.heads_shed.connect(func(_s, n): shed.append(n))
	sim._damage_spirit(j, j.max_hp * 0.4)   # 60% 남음 → 첫 문턱(0.67) 넘음
	assert_eq(shed, [6], "머리가 떨어짐")
	assert_gt(j.speed, speed0, "빨라짐")
	sim._damage_spirit(j, j.max_hp * 0.3)   # 30% → 둘째 문턱
	assert_eq(shed, [6, 3])
	sim._damage_spirit(j, 1.0)
	assert_eq(shed.size(), 2, "문턱마다 한 번만")


func test_all_yard3_units_have_art_and_counters() -> void:
	for id in ["bangsangsi", "deumeu", "cheoyong", "gumiho", "hwama", "yeoksin", "daejeok"]:
		assert_true(ResourceLoader.exists(UnitView.CHAR_DIR.path_join(id + ".png")), "%s 그림" % id)
	for sid in ["gumiho", "hwama", "yeoksin", "daejeok"]:
		for gid in DataDB.spirits[sid]["countered_by"]:
			assert_true(DataDB.guardians.has(gid), "%s를 푸는 %s가 있음" % [sid, gid])
