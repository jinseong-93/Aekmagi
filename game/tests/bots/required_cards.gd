extends SceneTree
## 판마다 "꼭 있어야 하는 수호물"(2026-11-27 사용자: "각 라운 or 마당 마다 특정 기물을 필수로 사용해야 클리어 가능한 조건인 경우가 있나 ?").
## 들고 가는 카드(사람 기본 = 추천 6장, 카드가 적은 판은 전부)에서 하나씩 빼고 — 카드가 많은 판은 빈자리를 다음 추천 카드로 채움 —
## 봇(두 전략 중 잘한 쪽)이 시드 3개로 깨는지 본다. 걸개·해태(기본)는 빼지 않는다.
## 출력 한 줄: <판> 기본 <승수>/3 | <빼 본 카드>:<승수>/3[액막이 평균] …  — 0/3이면 그 카드가 꼭 필요.
## 실행: GODOT --headless --path game -s res://tests/bots/required_cards.gd [-- stage_02 stage_14 …]
## 측정 도구(테스트 아님). 빠른 봇 기준이라 "사람에게 꼭 필요"보다 느슨한 잣대.

const BASICS := ["talisman_stand", "haetae"]


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var defs := DataLoader.load_all()
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = defs["stage_order"] + defs["challenge_order"]
	var max_n := int(defs["balance"]["loadout_max"])
	for id in ids:
		var st: Dictionary = defs["stages"][id]
		var base_cards: Array = DataLoader.recommend_loadout(st, defs["guardians"], defs["spirits"], max_n)
		var line := "%s 기본 %s |" % [id, _score(defs, id, base_cards)]
		for card in base_cards:
			if BASICS.has(card):
				continue
			var without: Dictionary = st.duplicate()
			without["cards"] = st["cards"].filter(func(c): return c != card)
			without.erase("recommend")
			var cards := DataLoader.recommend_loadout(without, defs["guardians"], defs["spirits"], max_n)
			line += " %s:%s" % [defs["guardians"][card]["name"], _score(defs, id, cards)]
		print(line)
	quit()


func _score(defs: Dictionary, id: String, cards: Array) -> String:
	var wins := 0
	var amakki := 0
	for seed_value in BotRunner.SEEDS:
		var best := {}
		for strategy in ["balanced", "wall"]:
			var st: Dictionary = defs["stages"][id].duplicate()
			st["cards"] = cards
			var r := StageBot.play(BattleSim.new(defs, st, seed_value), 900.0, strategy)
			best = r if best.is_empty() else StageBot.better(best, r)
		wins += int(best["cleared"])
		amakki += int(best["amakki_used"])
	return "%d/3%s" % [wins, ("(액%d)" % amakki) if amakki > 0 else ""]
