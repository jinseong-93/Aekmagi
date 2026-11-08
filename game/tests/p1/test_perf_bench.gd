extends GutTest
## 성능 측정 판이 깨지지 않게: 계산식(평균 FPS·1% 저점)이 맞고, 판이 잡귀·투사체 수를 유지한다.

const PerfBench := preload("res://tests/perf/perf_bench.gd")


func test_summary_math() -> void:
	# 99프레임은 1/60초, 1프레임은 1/10초 → 1% 저점 = 10 FPS, 평균 = 100 / (99/60 + 0.1)
	var f := PackedFloat32Array()
	for i in 99:
		f.append(1.0 / 60.0)
	f.append(0.1)
	var r: Dictionary = PerfBench.summarize(f, PackedFloat32Array([1000.0, 3000.0]), PackedFloat32Array([500.0]), PackedFloat32Array([10.0, 20.0]))
	assert_eq(r["frames"], 100)
	assert_almost_eq(r["low1_fps"], 10.0, 0.01, "가장 느린 1%의 FPS")
	assert_almost_eq(r["avg_fps"], 100.0 / (99.0 / 60.0 + 0.1), 0.01)
	assert_almost_eq(r["cpu_avg_ms"], 2.0, 0.001)
	assert_almost_eq(r["cpu_max_ms"], 3.0, 0.001)
	assert_almost_eq(r["draw_avg"], 15.0, 0.001)


func test_bench_keeps_load() -> void:
	var b: Node = load("res://tests/perf/perf_bench.tscn").instantiate()
	b.quit_when_done = false
	b.warmup_sec = 0.2
	b.measure_sec = 0.3
	add_child_autofree(b)
	await wait_seconds(0.4)
	var sim: BattleSim = b.battle.sim
	b._process(0.0)   # 채우기 직후에 센다(프레임 사이엔 맞아서 줄어든 상태라 게임 속도에 따라 들쭉날쭉 — 2026-11-08 1.5배 뒤 흔들림)
	assert_gte(sim.spirits.size(), b.spirit_count, "잡귀 수 유지")
	assert_gte(sim.projectiles.size(), b.projectile_count, "투사체 수 유지")
	assert_eq(sim.result, BattleSim.Result.PLAYING, "측정 중 판이 안 끝남")
	await wait_seconds(0.3)
	assert_true(b._done, "측정이 끝남")
	SaveManager.load_save()
