extends SceneTree
## 사람 흉내 봇으로 1판부터 차례로 "한 사람의 플레이"를 흉내 낸다(2026-11-27 사용자: "응 사람 흉내 봇부터 진행해줘").
## 지면 같은 판을 다시 하고(max_tries까지), 진 경험으로 배운다:
##   - 장승 먼저(벽 전략): 모두 합쳐 wall_after_losses번 지면 깨닫는다(익숙한 사람은 처음부터)
##   - 그 판에서 처음 열린 수호물의 쓰임: 그 판에서 learns_new_card_after_losses번 지면 안다
## 판마다 플레이 기록과 같은 형식(JSON 한 줄)으로 <저장폴더>/<실력>_<사람번호>.jsonl에 남긴다
## → `python3 tools/play_log_report.py <저장폴더>/*.jsonl`로 판별 표(첫 승까지 도전 수·진 원인·액막이)를 본다.
## 실행(저장소 루트): GODOT --headless --path game -s res://tests/bots/human_campaign.gd -- <저장폴더> <novice|normal|skilled> [사람 수=3] [--challenges] [--stages=stage_09,stage_16]
## --stages: 그 판만(고친 판 다시 재기). 3판 넘는 판은 "장승 먼저"를 이미 깨달은 사람으로 시작(거기까지 오며 졌을 테니).
## 테스트가 아니라 측정 도구. 게임 결과에 손대지 않는다(플레이어 조작만).

const PROFILES_PATH := "res://tests/bots/human_profiles.json"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out_dir: String = args[0]
	var key: String = args[1]
	var players := int(args[2]) if args.size() > 2 and args[2].is_valid_int() else 3
	var with_challenges := args.has("--challenges")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var prof: Dictionary = DataLoader.load_json(PROFILES_PATH)[key]
	var defs := DataLoader.load_all()
	var speed := float(defs["balance"]["game_speed"])
	var order: Array = defs["stage_order"].duplicate()
	if with_challenges:
		order += defs["challenge_order"]
	for a in args:
		if a.begins_with("--stages="):
			order = Array(a.trim_prefix("--stages=").split(","))
	for p in range(1, players + 1):
		var f := FileAccess.open(out_dir.path_join("%s_%d.jsonl" % [key, p]), FileAccess.WRITE)
		var losses_total := 0
		var wall_learned := bool(prof.get("uses_wall_strategy_from_start", false)) or DataLoader.stage_number(order[0]) > 2
		var line := "%s %d:" % [key, p]
		for id in order:
			var number := DataLoader.stage_number(id)
			var newest: Array = []
			if not DataLoader.is_challenge(id):
				for g in defs["guardians"]:
					if int(defs["guardians"][g]["unlock_stage"]) == number and number > 1:
						newest.append(g)
			var stage_losses := 0
			var won := false
			for t in range(1, int(prof["max_tries"]) + 1):
				var unknown: Array = newest if stage_losses < int(prof["learns_new_card_after_losses"]) else []
				var sim := SimFactory.make_stage(id, p * 1000 + t * 17 + number)
				var bot := HumanBot.new(sim, prof, hash([key, p, id, t]), unknown)
				bot.strategy = "wall" if wall_learned else "balanced"
				var amakki: Array = []
				sim.amakki_used.connect(func(row: int): amakki.append([snappedf(sim.time_sec, 0.1), row]))
				var first: Array = []
				var placed := {}
				sim.guardian_placed.connect(func(g):
					placed[g.def_id] = int(placed.get(g.def_id, 0)) + 1
					if sim.time_sec <= 30.0:
						first.append(g.def_id))
				while sim.result == BattleSim.Result.PLAYING and sim.time_sec < 900.0:
					bot.step()
					sim.tick()
				won = sim.result == BattleSim.Result.WON
				f.store_line(JSON.stringify({"stage": id, "try": t, "result": "win" if won else "lose",
					"play_sec": snappedf(sim.time_sec / speed, 0.1), "game_sec": snappedf(sim.time_sec, 0.1), "ff_sec": 0.0,
					"defeated": sim.spirits_defeated, "breach_row": sim.breached_row, "breach_by": sim.breached_by,
					"amakki": amakki, "first_placed": first, "placed": placed, "stars": [], "cards": Array(sim.stage["cards"])}))
				if won:
					break
				stage_losses += 1
				losses_total += 1
				if not wall_learned and losses_total >= int(prof["wall_after_losses"]):
					wall_learned = true
			line += " %s:%s" % [id.trim_prefix("stage_"), str(stage_losses + 1) if won else "X"]
		f.close()
		print(line)
	quit()
