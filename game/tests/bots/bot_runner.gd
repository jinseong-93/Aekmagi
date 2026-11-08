class_name BotRunner
extends RefCounted
## 봇 테스트 공용: 스테이지를 여러 시드로 돌리고 results.csv에 기록.

const RESULTS_PATH := "res://tests/bots/results.csv"
const SEEDS := [-1, 11, 22]  # -1 = 스테이지 기본 시드


static func run_stage(stage_id: String) -> Array:
	var results := []
	for seed_value in SEEDS:
		var r := play_best(stage_id, seed_value)
		r["seed"] = seed_value
		record(r)
		results.append(r)
	return results


## 두 전략(골고루·장승 도배)을 모두 돌려 더 잘한 쪽. 난이도는 "가장 쉬운 길"로 잰다.
static func play_best(stage_id: String, seed_value: int) -> Dictionary:
	var best := {}
	for strategy in ["balanced", "wall"]:
		var r := StageBot.play(SimFactory.make_stage(stage_id, seed_value), 900.0, strategy)
		best = r if best.is_empty() else StageBot.better(best, r)
	return best


static func record(r: Dictionary) -> void:
	var is_new := not FileAccess.file_exists(RESULTS_PATH)
	var f := FileAccess.open(RESULTS_PATH, FileAccess.READ_WRITE if not is_new else FileAccess.WRITE)
	if f == null:
		return
	if is_new:
		f.store_line("date,stage,seed,cleared,game_sec,amakki_used,talisman_left")
	f.seek_end()
	f.store_line("%s,%s,%d,%s,%.1f,%d,%d" % [Time.get_date_string_from_system(), r["stage"], r["seed"],
		r["cleared"], r["game_sec"], r["amakki_used"], r["talisman_left"]])
