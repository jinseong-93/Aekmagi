extends GutTest
## QA: human_bot_has_limits — 사람 흉내 봇은 놓은 뒤 생각하는 시간 동안 다시 놓지 않고, 부적을 놓치는 확률을 따르며,
## 모르는 카드(처음 본 수호물)는 쓰지 않는다. 같은 시드면 같은 판. (2026-11-27 사용자: "응 사람 흉내 봇부터 진행해줘")

var profiles: Dictionary


func before_all() -> void:
	profiles = DataLoader.load_json("res://tests/bots/human_profiles.json")


func _run(sim: BattleSim, bot: HumanBot, sec: float) -> void:
	while sim.result == BattleSim.Result.PLAYING and sim.time_sec < sec:
		bot.step()
		sim.tick()


func test_waits_think_time_between_placements() -> void:
	var prof: Dictionary = profiles["novice"]
	var sim := SimFactory.make_stage("stage_03", -1)
	var bot := HumanBot.new(sim, prof, 1)
	var times: Array = []
	sim.guardian_placed.connect(func(_g): times.append(sim.time_sec))
	_run(sim, bot, 120.0)
	assert_gt(times.size(), 3, "놓기는 함")
	for i in range(1, times.size()):
		assert_gte(times[i] - times[i - 1], float(prof["think_sec"][0]) - 0.05, "놓은 뒤 생각하는 시간")


func test_drop_miss_and_unknown_cards() -> void:
	var prof: Dictionary = profiles["normal"].duplicate()
	prof["drop_miss"] = 1.0
	var sim := SimFactory.make_stage("stage_02", -1)
	var bot := HumanBot.new(sim, prof, 2, ["jangseung"])
	var collected := [0]
	sim.drop_removed.connect(func(_d, got): collected[0] += int(got))
	var walls := [0]
	sim.guardian_placed.connect(func(g): walls[0] += int(g.def_id == "jangseung"))
	_run(sim, bot, 90.0)
	assert_eq(collected[0], 0, "놓치는 확률 1이면 하나도 안 주움")
	assert_eq(walls[0], 0, "모르는 카드(장승)는 안 씀")


func test_same_seed_same_game() -> void:
	var results := []
	for i in 2:
		var sim := SimFactory.make_stage("stage_04", 11)
		var bot := HumanBot.new(sim, profiles["normal"], 7)
		_run(sim, bot, 150.0)
		results.append([sim.time_sec, sim.talisman, sim.spirits_defeated, sim.result])
	assert_eq(results[0], results[1])
