extends GutTest
## 같은 시드 + 같은 조작이면 같은 판이 나온다. 아무것도 안 하면 1스테이지는 진다(난이도가 0은 아님).


func _run_idle(seed_value: int) -> Array:
	var sim := SimFactory.make_stage("stage_01", seed_value)
	var log := []
	# 람다에서 sim을 잡으면 sim ↔ 연결이 서로 붙잡아 메모리가 새므로 시그널 인자만 쓴다.
	sim.spirit_spawned.connect(func(s): log.append([s.uid, s.row]))
	sim.drop_spawned.connect(func(d): log.append([d.uid, d.spawn_time, d.row, d.x]))
	while sim.result == BattleSim.Result.PLAYING and sim.time_sec < 600.0:
		sim.tick()
	log.append([sim.result, sim.breached_row, sim.tick_count])
	return log


func test_same_seed_same_battle() -> void:
	assert_eq(_run_idle(42), _run_idle(42))


func test_different_seed_differs() -> void:
	assert_ne(_run_idle(1), _run_idle(2))


func test_idle_player_loses_stage_01() -> void:
	var sim := SimFactory.make_stage("stage_01")
	while sim.result == BattleSim.Result.PLAYING and sim.time_sec < 600.0:
		sim.tick()
	assert_eq(sim.result, BattleSim.Result.LOST)
