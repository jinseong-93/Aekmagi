class_name PuddleAbility
extends Ability
## 잡귀 능력(물귀신): 새 칸에 들어설 때마다 그 칸에 물웅덩이를 남긴다.
## 웅덩이 칸의 수호물은 duration_sec 동안 공격 속도가 attack_speed_factor배가 된다. 감속된 동안엔 남기지 못한다.

var _last_col := -999


static func required_params() -> PackedStringArray:
	return PackedStringArray(["duration_sec", "attack_speed_factor"])


func tick(sim: BattleSim, unit, _dt: float) -> void:
	var col := int(floor(unit.x))
	if col == _last_col:
		return
	_last_col = col
	# 감속(청사초롱)에 걸린 동안엔 웅덩이를 못 남긴다 — 그 칸은 그냥 지나감
	if unit.slow_factor < 1.0:
		return
	if col >= 0 and col < sim.cols:
		sim.add_puddle(unit.row, col, params["duration_sec"], params["attack_speed_factor"])
