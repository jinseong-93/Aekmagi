extends SceneTree
## 난이도 측정(tools/check_monotonic.py가 부름): 지금 스테이지 파일로 모든 카드를 쓰는 봇을 시드 3개로 돌려
## 점수 = 진 판 × 3 + 쓴 액막이 수 를 출력한다. 강도 k를 올리면 점수가 줄지 않아야(단조) 자동 조정이 믿을 만하다.
##   GODOT --headless --path game -s res://tests/bots/difficulty_probe.gd -- stage_05

func _initialize() -> void:
	var id: String = OS.get_cmdline_user_args()[0]
	var losses := 0
	var used := 0
	for seed_value in BotRunner.SEEDS:
		var r := StageBot.play(SimFactory.make_stage(id, seed_value))
		if not r["cleared"]:
			losses += 1
		used += int(r["amakki_used"])
	print("PROBE %s score=%d losses=%d amakki=%d" % [id, losses * 3 + used, losses, used])
	quit()
