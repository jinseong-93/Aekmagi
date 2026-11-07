class_name ProduceAbility
extends Ability
## 일정 시간마다 자기 칸에 부적을 만든다(플레이어가 탭해서 줍는다).

var _timer := -1.0


static func required_params() -> PackedStringArray:
	return PackedStringArray(["amount", "interval_sec", "first_delay_sec"])


func tick(sim: BattleSim, unit: BattleSim.Guardian, dt: float) -> void:
	if _timer < 0.0:
		_timer = params["first_delay_sec"]
	_timer -= dt
	if _timer <= 0.0:
		sim.spawn_drop(BattleSim.DropKind.PRODUCED, int(params["amount"]), unit.row, unit.center_x())
		_timer += params["interval_sec"]
