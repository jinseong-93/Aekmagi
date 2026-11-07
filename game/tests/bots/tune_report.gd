extends SceneTree
## 밸런스 조정용 보고서(테스트 아님): 스테이지마다 "봇이 벽을 쓸 때 / 안 쓸 때"를 시드 3개로 비교.
## 실행: GODOT --headless --path game -s res://tests/bots/tune_report.gd [-- stage_03 …]
## 보는 법: 새 수호물이 그 스테이지의 잡귀를 "푸는지" — 안 쓰면 비상 부적을 쓰거나 지고, 쓰면 깨야 한다.

func _initialize() -> void:
	var defs := DataLoader.load_all()
	var ids: Array = OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = defs["stage_order"]
	for id in ids:
		for use_wall in [true, false]:
			var line := "%s 벽%s:" % [id, "O" if use_wall else "X"]
			for seed_value in BotRunner.SEEDS:
				var sim := SimFactory.make_stage(id, seed_value)
				var bot := StageBot.new(sim)
				if not use_wall:
					bot.wall = ""
				var em := [0]
				sim.emergency_fired.connect(func(_r): em[0] += 1)
				var closest := 99.0
				while sim.result == BattleSim.Result.PLAYING and sim.time_sec < 900.0:
					bot.step()
					sim.tick()
					for s in sim.spirits:
						closest = minf(closest, s.x)
				line += "  [%s 비상%d 최근접%.1f 부적%d]" % ["승" if sim.result == BattleSim.Result.WON else "패", em[0], closest, sim.talisman]
			print(line)
	quit()
