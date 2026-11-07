class_name GrowAbility
extends Ability
## 잡귀 능력(그슨대): 시간이 지날수록 커진다. 크기·최대 체력·공격력이 같은 배수로 늘고 max_factor에서 멈춘다.
## 늘어나는 체력만큼 지금 체력도 늘어나므로, 빨리 집중 공격할수록 쉽다.

var _t := 0.0


static func required_params() -> PackedStringArray:
	return PackedStringArray(["rate_per_sec", "max_factor"])


func tick(sim: BattleSim, unit, dt: float) -> void:
	_t += dt
	var f := minf(1.0 + float(params["rate_per_sec"]) * _t, params["max_factor"])
	if f != unit.size_factor:
		sim.grow_spirit(unit, f)
