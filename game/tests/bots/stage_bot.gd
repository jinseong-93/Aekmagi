class_name StageBot
extends RefCounted
## 플레이어 조작(place, collect_drop)만 쓰는 단순한 봇. 화면에 보이는 정보만 읽는다.
## 전략: 떨어진 부적은 반응 시간 뒤 줍기 → 잡귀가 보이는 줄에 해태가 없으면 해태 →
##       부적 걸개 col 0을 채움 → 남는 부적으로 해태를 줄마다 2마리까지.

const REACTION_SEC := 0.6   # 사람처럼 부적이 땅에 닿고 조금 뒤에 줍는다
const STAND_COL := 0
const HAETAE_COLS := [1, 2]

var sim: BattleSim


func _init(battle: BattleSim) -> void:
	sim = battle


func step() -> void:
	for d in sim.drops.duplicate():
		if sim.time_sec >= d.land_time + REACTION_SEC:
			sim.collect_drop(d.uid)
	_try_build()


func _try_build() -> void:
	# 1) 잡귀가 있는데 해태가 없는 줄
	for row in sim.rows:
		if _spirits_in(row) > 0 and _haetae_in(row) == 0:
			_place_haetae(row)
			return
	# 2) 부적 걸개
	for row in [2, 1, 3, 0, 4]:
		if sim.guardian_at(row, STAND_COL) == null:
			if sim.place("talisman_stand", row, STAND_COL):
				return
			break
	# 3) 해태를 줄마다 고르게
	var best_row := -1
	for row in sim.rows:
		if _haetae_in(row) < HAETAE_COLS.size():
			if best_row < 0 or _haetae_in(row) < _haetae_in(best_row) or \
					(_haetae_in(row) == _haetae_in(best_row) and _spirits_in(row) > _spirits_in(best_row)):
				best_row = row
	if best_row >= 0:
		_place_haetae(best_row)


func _place_haetae(row: int) -> bool:
	for col in HAETAE_COLS:
		if sim.guardian_at(row, col) == null:
			return sim.place("haetae", row, col)
	return false


func _haetae_in(row: int) -> int:
	var n := 0
	for col in sim.cols:
		var g := sim.guardian_at(row, col)
		if g != null and g.def_id == "haetae":
			n += 1
	return n


func _spirits_in(row: int) -> int:
	var n := 0
	for s in sim.spirits:
		if s.row == row:
			n += 1
	return n


## 한 판을 끝까지 돌리고 기록용 결과를 돌려준다.
static func play(battle: BattleSim, max_sec: float = 900.0) -> Dictionary:
	var bot := StageBot.new(battle)
	var emergencies := [0]
	battle.emergency_fired.connect(func(_r): emergencies[0] += 1)
	while battle.result == BattleSim.Result.PLAYING and battle.time_sec < max_sec:
		bot.step()
		battle.tick()
	return {
		"stage": battle.stage["id"],
		"cleared": battle.result == BattleSim.Result.WON,
		"game_sec": snappedf(battle.time_sec, 0.1),
		"emergency_used": emergencies[0],
		"talisman_left": battle.talisman,
	}
