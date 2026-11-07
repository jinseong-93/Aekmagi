extends GutTest
## QA: bot_stage_01_clearable — 플레이어 조작만 쓰는 봇이 1스테이지를 깰 수 있다.
## 결과는 tests/bots/results.csv에 날짜와 함께 누적한다.

const RESULTS_PATH := "res://tests/bots/results.csv"
const SEEDS := [-1, 11, 22]  # -1 = 스테이지 기본 시드


func test_bot_stage_01_clearable() -> void:
	for seed_value in SEEDS:
		var sim := SimFactory.make_stage("stage_01", seed_value)
		var r := StageBot.play(sim)
		_record(r, seed_value)
		assert_true(r["cleared"], "seed %d: 봇이 1스테이지를 못 깸 %s" % [seed_value, r])


func _record(r: Dictionary, seed_value: int) -> void:
	var is_new := not FileAccess.file_exists(RESULTS_PATH)
	var f := FileAccess.open(RESULTS_PATH, FileAccess.READ_WRITE if not is_new else FileAccess.WRITE)
	if f == null:
		return
	if is_new:
		f.store_line("date,stage,seed,cleared,game_sec,emergency_used,talisman_left")
	f.seek_end()
	f.store_line("%s,%s,%d,%s,%.1f,%d,%d" % [Time.get_date_string_from_system(), r["stage"], seed_value,
		r["cleared"], r["game_sec"], r["emergency_used"], r["talisman_left"]])
