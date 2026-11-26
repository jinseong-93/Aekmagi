extends GutTest
## 2026-11-26 같은 실수를 다시 겪지 않게:
## 1) 밸런스 보고서(tune_report)가 "그 수호물 없이"를 잴 때 봇 역할 목록에 마당 3 역할이 빠져 있어, 없애지 못한 채 "차이 없음"으로 나왔다
##    → 봇이 카드를 맡기는 역할은 모두 보고서 목록에 있어야 한다.
## 2) 추천 카드가 잡귀 하나에 푸는 카드를 둘 다 넣어(혼불: 장승·체) 다른 잡귀를 푸는 카드(방상시)가 6장에서 밀려났다
##    → 판에 나오는 잡귀마다 푸는 카드가 하나씩 추천에 들어가야 한다(자리가 남는 한).


func test_every_bot_role_is_in_tune_report() -> void:
	var all_cards: Array = DataDB.guardians.keys()
	var sim := SimFactory.make([], all_cards)
	var bot := StageBot.new(sim)
	var text := FileAccess.get_file_as_string("res://tests/bots/tune_report.gd")
	var roles_seen := 0
	for prop in bot.get_property_list():
		var name: String = prop["name"]
		var v = bot.get(name)
		if v is String and all_cards.has(v):
			roles_seen += 1
			assert_true(text.contains('"%s"' % name), "tune_report가 역할 '%s'(%s)를 뺄 수 있어야 함" % [name, v])
	assert_gte(roles_seen, 10, "봇이 카드 대부분에 역할을 줌")


func test_recommend_covers_each_spirit_with_one_counter() -> void:
	var max_n := int(DataDB.balance["loadout_max"])
	for id in DataDB.stage_order + DataDB.challenge_order:
		var st := DataDB.get_stage(id)
		if st["cards"].size() <= max_n or st.has("recommend"):
			continue   # 추천을 데이터로 적어 둔 판(challenge_03)은 그 추천을 그대로 씀
		var rec := DataLoader.recommend_loadout(st, DataDB.guardians, DataDB.spirits, max_n)
		var seen := []
		for ev in st["spawns"]:
			if not seen.has(ev["spirit"]):
				seen.append(ev["spirit"])
		var needed := 2   # 걸개·해태
		for sid in seen:
			var counters: Array = DataDB.spirits[sid].get("countered_by", []).filter(func(c): return st["cards"].has(c))
			if counters.is_empty():
				continue
			needed += 1
			if needed > max_n:
				break
			var covered := false
			for c in counters:
				covered = covered or rec.has(c)
			assert_true(covered, "%s: %s을(를) 푸는 카드가 추천에 없음 %s" % [id, sid, rec])
	var r26 := DataLoader.recommend_loadout(DataDB.get_stage("stage_26"), DataDB.guardians, DataDB.spirits, max_n)
	assert_true(r26.has("bangsangsi"), "26판: 구미호를 푸는 방상시")
