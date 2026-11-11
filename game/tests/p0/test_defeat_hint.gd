extends GutTest
## QA: defeat_hint_explains_loss — 지면 판 기록만으로 "왜 졌는지" 한 줄을 고른다(balance.json defeat_hints 순서대로):
## 넘은 잡귀를 푸는 수호물을 그 줄에 안 놓음 → 벽이 없었음 → 액막이가 남음 → 공격수가 없었음 → 걸개가 적음 → 기본.
## 먹혀서 없어진 수호물도 "놓았던 것"으로 치고, 들고 오지 않은 카드는 권하지 않으며, 이긴 판엔 힌트가 없다.

const ROW := 2


func _lose(cards: Array, spirit: String, setup: Callable = Callable()) -> BattleSim:
	var sim := SimFactory.make([], cards)
	sim.talisman = 5000
	if setup.is_valid():
		setup.call(sim)
	SimFactory.put_spirit(sim, spirit, ROW, 0.3)
	SimFactory.run_seconds(sim, 5.0)
	assert_eq(sim.result, BattleSim.Result.LOST, "담장을 넘어 짐")
	assert_eq(sim.breached_row, ROW)
	assert_eq(sim.breached_by, spirit, "넘은 잡귀가 기록됨")
	return sim


func _type(sim: BattleSim) -> String:
	return DefeatHint.pick(sim).get("type", "")


func test_no_counter_names_spirit_and_guardian() -> void:
	# 혼불이 넘었고 장승을 들고 왔는데 그 줄에 안 놓음
	var sim := _lose(["talisman_stand", "haetae", "jangseung"], "honbul", func(s): s.place("haetae", ROW + 1, 6))
	var hint := DefeatHint.pick(sim)
	assert_eq(hint["type"], "no_counter")
	assert_string_contains(hint["text"], DataDB.spirits["honbul"]["name"])
	assert_string_contains(hint["text"], DataDB.guardians["jangseung"]["name"])
	assert_false(hint["text"].contains("{"), "이름 자리가 남지 않음")


func test_counter_placed_then_eaten_still_counts() -> void:
	# 다른 줄에만 벽이 있고, 뚫린 줄엔 장승을 놓았다가 거둠(=먹힌 것과 같음) → 푸는 카드·벽 힌트는 안 나옴
	var sim := _lose(["talisman_stand", "haetae", "jangseung"], "honbul", func(s):
		s.place("jangseung", ROW, 8)
		s.remove_guardian(ROW, 8))
	assert_ne(_type(sim), "no_counter")
	assert_ne(_type(sim), "no_wall")
	assert_eq(_type(sim), "amakki_unused", "다음 차례: 액막이가 남음")


func test_counter_not_in_loadout_is_not_suggested() -> void:
	# 불가사리가 넘었지만 소금 단지를 안 들고 옴 → 푸는 카드 힌트 대신 벽 힌트
	var sim := _lose(["talisman_stand", "haetae", "jangseung"], "bulgasari")
	assert_eq(_type(sim), "no_wall")
	assert_string_contains(DefeatHint.pick(sim)["text"], DataDB.guardians["jangseung"]["name"])


func test_no_wall_skipped_when_stage_has_no_wall_card() -> void:
	# 1판처럼 벽 카드가 없는 판: 벽을 권하지 않음
	var sim := _lose(["talisman_stand", "haetae"], "egg_ghost")
	assert_eq(_type(sim), "amakki_unused")


func test_later_rules_in_order() -> void:
	var with_wall := func(s):
		s.place("jangseung", ROW, 8)
		s.remove_guardian(ROW, 8)
	# 액막이를 썼고 그 줄에 공격수가 없었음
	var sim := _lose(["talisman_stand", "haetae", "jangseung"], "egg_ghost", func(s):
		with_wall.call(s)
		s.amakki_left = 0)
	assert_eq(_type(sim), "no_shooter")
	# 공격수도 놓았었지만 걸개가 적음
	var sim2 := _lose(["talisman_stand", "haetae", "jangseung"], "egg_ghost", func(s):
		with_wall.call(s)
		s.amakki_left = 0
		s.place("haetae", ROW, 7)
		s.remove_guardian(ROW, 7))
	assert_eq(_type(sim2), "few_producers")
	# 걸개도 넉넉했음 → 기본 글
	var sim3 := _lose(["talisman_stand", "haetae", "jangseung"], "egg_ghost", func(s):
		with_wall.call(s)
		s.amakki_left = 0
		s.place("haetae", ROW, 7)
		s.remove_guardian(ROW, 7)
		for r in s.rows:
			if r != ROW:
				s.card_cooldowns["talisman_stand"] = 0.0
				s.place("talisman_stand", r, 8))
	assert_eq(_type(sim3), "default")
	assert_ne(DefeatHint.pick(sim3)["text"], "")


func test_no_hint_unless_lost() -> void:
	var sim := SimFactory.make([], ["haetae"])
	assert_true(DefeatHint.pick(sim).is_empty(), "하는 중엔 없음")
	sim.result = BattleSim.Result.WON
	assert_true(DefeatHint.pick(sim).is_empty(), "이긴 판엔 없음")


func test_every_rule_type_is_handled_and_default_is_last() -> void:
	var rules: Array = DataDB.balance["defeat_hints"]
	assert_eq(rules[-1]["type"], "default", "마지막은 언제나 걸리는 기본 글")
	for r in rules:
		assert_false(str(r["text"]).contains("{spirit}") and r["type"] != "no_counter", "잡귀 이름은 푸는 카드 힌트에만")
