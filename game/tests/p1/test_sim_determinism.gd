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


## 스테이지 파일은 이제 잡귀 줄을 모두 적어 두고 하늘 부적도 없어서(2026-11-08) 시드가 판을 바꾸지 않는다.
## 줄을 안 적은 웨이브("무작위 줄")는 여전히 시드로 정해지는지 확인.
func test_different_seed_differs_for_unlaned_spawns() -> void:
	var spawns := []
	for i in 20:
		spawns.append({"time": 1.0 + i, "spirit": "egg_ghost"})
	var rows_for := func(seed_value: int) -> Array:
		var defs := DataLoader.load_all()
		var stage := {"id": "stage_test", "name": "t", "seed": 7, "cards": ["haetae"], "big_waves": [], "spawns": spawns}
		var sim := BattleSim.new(defs, stage, seed_value)
		var rows := []
		sim.spirit_spawned.connect(func(s): rows.append(s.row))
		while sim.time_sec < 25.0 and sim.result == BattleSim.Result.PLAYING:
			sim.tick()
		return rows
	assert_eq(rows_for.call(1), rows_for.call(1), "같은 시드 = 같은 줄")
	assert_ne(rows_for.call(1), rows_for.call(2), "다른 시드 = 다른 줄")


func test_idle_player_loses_stage_01() -> void:
	var sim := SimFactory.make_stage("stage_01")
	while sim.result == BattleSim.Result.PLAYING and sim.time_sec < 600.0:
		sim.tick()
	assert_eq(sim.result, BattleSim.Result.LOST)
