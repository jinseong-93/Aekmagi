class_name LaneHopAbility
extends Ability
## 잡귀 능력(이무기): interval_sec마다 위나 아래 옆 줄로 몸을 옮긴다(시드 고정 난수, 가장자리면 안쪽으로).
## 한 줄만 막아서는 못 막는다 → 여러 줄에 공격수가 필요. 물고 있던 것도 놓고 옮긴다.

var _t := 0.0


static func required_params() -> PackedStringArray:
	return PackedStringArray(["interval_sec"])


func tick(sim: BattleSim, unit, dt: float) -> void:
	_t += dt
	if _t >= float(params["interval_sec"]):
		_t = 0.0
		sim.hop_lane(unit)
