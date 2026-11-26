extends SceneTree
## 밸런스 조정용 보고서(테스트 아님): 두 전략(골고루·장승 도배) 중 잘한 쪽으로, 스테이지마다 "가장 최근에 열린 수호물을 쓸 때 / 안 쓸 때"를 시드 3개로 비교.
## 실행: GODOT --headless --path game -s res://tests/bots/tune_report.gd [-- stage_05 …]
## 보는 법: 새 수호물이 그 스테이지의 잡귀를 "푸는지" — 안 쓰면 비상 부적을 쓰거나 지고, 쓰면 깨야 한다.

func _initialize() -> void:
	var defs := DataLoader.load_all()
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = defs["stage_order"]
	for id in ids:
		var target := _newest_card(defs, id)
		for use_target in [true, false]:
			if target == "" and not use_target:
				continue
			var line := "%s %s%s:" % [id, defs["guardians"].get(target, {}).get("name", "(비교 없음)"), "O" if use_target else "X"]
			for seed_value in BotRunner.SEEDS:
				# 두 전략 중 더 잘한 쪽(이김 > 액막이 적게 > 부적 많이)
				var best := {}
				for strategy in ["balanced", "wall"]:
					var r := _run(id, seed_value, target, use_target, strategy)
					if best.is_empty() or _better(r, best):
						best = r
				line += "  [%s 액막이%d 최근접%.1f 부적%d]" % ["승" if best["won"] else "패", best["em"], best["closest"], best["talisman"]]
			print(line)
	quit()


func _run(id: String, seed_value: int, target: String, use_target: bool, strategy: String) -> Dictionary:
	var sim := SimFactory.make_stage(id, seed_value)
	var bot := StageBot.new(sim)
	bot.strategy = strategy
	if not use_target:
		for role in ["producer", "shooter", "wall", "slow_shooter", "smasher", "thorn_wall", "stopper", "salter", "revealer", "mirrorer", "warder"]:
			if bot.get(role) == target:
				bot.set(role, "")
	var em := [0]
	sim.amakki_used.connect(func(_r): em[0] += 1)
	var closest := 99.0
	while sim.result == BattleSim.Result.PLAYING and sim.time_sec < 900.0:
		bot.step()
		sim.tick()
		for s in sim.spirits:
			closest = minf(closest, s.x)
	return {"won": sim.result == BattleSim.Result.WON, "em": em[0], "closest": closest, "talisman": sim.talisman, "strategy": strategy}


func _better(a: Dictionary, b: Dictionary) -> bool:
	if a["won"] != b["won"]:
		return a["won"]
	if a["em"] != b["em"]:
		return a["em"] < b["em"]
	return a["talisman"] > b["talisman"]


## 이 스테이지에서 쓸 수 있는 카드 중 가장 늦게 열린 것(1스테이지 카드뿐이면 "").
func _newest_card(defs: Dictionary, stage_id: String) -> String:
	var best := ""
	var best_unlock := 1
	for card in defs["stages"][stage_id]["cards"]:
		var u := int(defs["guardians"][card]["unlock_stage"])
		if u > best_unlock:
			best_unlock = u
			best = card
	return best
