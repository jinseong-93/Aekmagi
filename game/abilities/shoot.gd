class_name ShootAbility
extends Ability
## 자기 줄 오른쪽(적 방향)으로 직선 투사체를 쏜다. 사거리 안에 잡귀가 있을 때만.

var _cooldown := 0.0


static func required_params() -> PackedStringArray:
	return PackedStringArray(["damage", "interval_sec", "range_cells", "projectile_speed_cells"])


func tick(sim: BattleSim, unit: BattleSim.Guardian, dt: float) -> void:
	_cooldown = maxf(_cooldown - dt, 0.0)
	if _cooldown > 0.0:
		return
	if not sim.has_target_ahead(unit.row, unit.center_x(), params["range_cells"]):
		return
	sim.fire_projectile(unit, params["damage"], params["projectile_speed_cells"])
	_cooldown = params["interval_sec"]
