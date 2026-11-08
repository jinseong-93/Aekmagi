extends GutTest
## QA: lane_warning_shows_danger — 막히지 않은 잡귀가 담장 가까이 오면 그 줄만 붉게 경고하고(가까울수록 진하게),
## 수호물에 막혀 무는 잡귀·먼 잡귀·끝난 판에는 경고하지 않는다. 액막이가 남아 있으면 액막이 버튼도 붉게 맥박친다.
## 경고는 그리기만 하고 판 결과를 바꾸지 않는다.

var START: float


func before_all() -> void:
	START = float(DataDB.layout["lane_warning"]["start_cells"])


func test_only_near_unblocked_lane_is_dangerous() -> void:
	var sim := SimFactory.make()
	SimFactory.put_spirit(sim, "egg_ghost", 1, START * 0.5)
	SimFactory.put_spirit(sim, "egg_ghost", 3, START + 2.0)   # 아직 멂
	var d := LaneWarningView.lane_danger(sim, START)
	assert_almost_eq(d[1], 0.5, 0.001, "가까이 온 줄")
	assert_eq(d[3], 0.0, "먼 줄은 조용")
	assert_eq(d[0] + d[2] + d[4], 0.0, "잡귀 없는 줄은 조용")


func test_closer_is_stronger() -> void:
	var sim := SimFactory.make()
	var s := SimFactory.put_spirit(sim, "egg_ghost", 2, START * 0.8)
	var far: float = LaneWarningView.lane_danger(sim, START)[2]
	s.x = START * 0.1
	assert_gt(LaneWarningView.lane_danger(sim, START)[2], far)


func test_blocked_spirit_does_not_warn() -> void:
	var sim := SimFactory.make([], ["jangseung"])
	sim.talisman = 1000
	assert_true(sim.place("jangseung", 2, 0))
	var s := SimFactory.put_spirit(sim, "egg_ghost", 2, 2.5)
	SimFactory.run_seconds(sim, 8.0)
	assert_true(s.attacking, "장승 앞에서 막혀 무는 중")
	assert_lt(s.x, START, "경고 거리 안까지 왔지만")
	assert_eq(LaneWarningView.lane_danger(sim, START)[2], 0.0, "막힌 잡귀는 경고 안 함(장승 앞에 늘 쌓여 경고가 끊이지 않게 됨)")


func test_no_warning_after_battle_end() -> void:
	var sim := SimFactory.make()
	SimFactory.put_spirit(sim, "egg_ghost", 0, 0.2)
	sim.result = BattleSim.Result.LOST
	assert_eq(LaneWarningView.lane_danger(sim, START)[0], 0.0)


func test_battle_screen_draws_warning_and_hints_amakki() -> void:
	GameState.clear()
	SaveManager.data["tutorial_done"] = true
	var battle: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)
	var sim: BattleSim = battle.sim
	var hud: Hud = battle.hud
	assert_eq(hud.amakki_button.alert_level(), 0.0, "위험 없으면 액막이 버튼 평소대로")
	var s := SimFactory.put_spirit(sim, "egg_ghost", 4, START * 0.2)
	await wait_process_frames(2)
	assert_gt(battle.view.lane_warning.danger[4], 0.5, "판 화면이 위험을 읽음")
	assert_gt(hud.amakki_button.alert_level(), 0.0, "액막이 버튼 붉은 테두리")
	assert_true(sim.use_amakki(4))
	sim.spirits.erase(s)
	await wait_process_frames(2)
	assert_eq(hud.amakki_button.alert_level(), 0.0, "액막이를 다 쓰면 재촉하지 않음")
	SaveManager.load_save()


func test_warning_does_not_change_result() -> void:
	# 같은 판을 화면 없이 돌린 것과, 경고 계산을 매 틱 끼워 넣은 것이 같은 결과
	var a := SimFactory.make_stage("stage_03", 5)
	var b := SimFactory.make_stage("stage_03", 5)
	for i in 1800:
		a.tick()
		LaneWarningView.lane_danger(b, START)
		b.tick()
	assert_eq(a.spirits.size(), b.spirits.size())
	assert_eq(a.time_sec, b.time_sec)
	assert_eq(a.result, b.result)
