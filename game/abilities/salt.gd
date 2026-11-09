class_name SaltAbility
extends Ability
## 수호물 능력(소금 단지): interval_sec마다, 앞(오른쪽) range_cells 안에 잡귀가 있으면 소금을 뿌려
## 그 안의 같은 줄 잡귀 모두에게 damage(불 아님)를 주고 knockback_cells만큼 뒤로 밀어낸다.

var _cooldown := 0.0


static func required_params() -> PackedStringArray:
	return PackedStringArray(["interval_sec", "range_cells", "damage", "knockback_cells"])


func tick(sim: BattleSim, unit, dt: float) -> void:
	_cooldown = maxf(_cooldown - dt * sim.attack_speed_factor(unit), 0.0)
	if _cooldown > 0.0:
		return
	if not sim.has_target_ahead(unit.row, unit.center_x() - 0.5, params["range_cells"]):
		return
	sim.salt_burst(unit, params["range_cells"], params["damage"], params["knockback_cells"])
	_cooldown = params["interval_sec"]
