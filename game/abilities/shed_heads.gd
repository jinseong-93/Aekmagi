class_name ShedHeadsAbility
extends Ability
## 잡귀 능력(지하국 대적): 체력이 at_hp_ratios 아래로 떨어질 때마다 머리가 떨어지며(heads_left) 걷는 속도가 speed_factor배.
## 몰아칠수록 빨라지므로 끝까지 막아야 한다. 마당 3(2026-11-26).

var _done := 0


static func required_params() -> PackedStringArray:
	return PackedStringArray(["at_hp_ratios", "heads_left", "speed_factor"])


func on_damaged(sim: BattleSim, unit) -> void:
	var ratios: Array = params["at_hp_ratios"]
	while _done < ratios.size() and unit.hp <= unit.max_hp * float(ratios[_done]) and unit.hp > 0.0:
		sim.shed_heads(unit, int(params["heads_left"][_done]), float(params["speed_factor"]))
		_done += 1
