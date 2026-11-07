class_name SmashAbility
extends Ability
## 도깨비 방망이: windup_sec 동안 치켜들었다가 주변 (2×radius+1)² 칸을 한 번에 후려친다.
## repeat_sec = 0 이면 한 번 치고 떠난다(DESIGN "한 번 크게 후려침").
## repeat_sec > 0 이면 남아서, 범위 안에 잡귀가 있을 때 repeat_sec마다 다시 후려친다.

var _timer := -1.0
var _winding := false


static func required_params() -> PackedStringArray:
	return PackedStringArray(["damage", "radius_cells", "windup_sec", "repeat_sec"])


func tick(sim: BattleSim, unit, dt: float) -> void:
	var radius := int(params["radius_cells"])
	if not _winding:
		if _timer > 0.0:
			_timer -= dt
			return
		# 한 번만 치는 도깨비는 놓자마자 준비, 반복형은 범위에 잡귀가 올 때 준비
		if float(params["repeat_sec"]) > 0.0 and not sim.has_spirit_in_area(unit.row, unit.col, radius):
			return
		_winding = true
		_timer = params["windup_sec"]
		sim.smash_windup(unit, params["windup_sec"])
		return
	_timer -= dt
	if _timer > 0.0:
		return
	_winding = false
	sim.smash_area(unit, radius, params["damage"])
	if float(params["repeat_sec"]) > 0.0:
		_timer = params["repeat_sec"]
	else:
		sim.spend_guardian(unit)
