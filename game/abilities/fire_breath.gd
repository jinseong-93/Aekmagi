class_name FireBreathAbility
extends Ability
## 잡귀 능력(화마): 처음으로 멀리서 공격하는 잡귀. 앞(왼쪽) range_cells 안 같은 줄에 수호물이 있으면 제자리에 서서
## 초당 dps로 불을 뿜는다(벽 뒤 공격수가 탐). 불에 안 타는 수호물(드므, fireproof)에겐 안 뿜고 걸어가 문다.
## 마당 3(2026-11-26).


static func required_params() -> PackedStringArray:
	return PackedStringArray(["range_cells", "dps"])


func holds_position(sim: BattleSim, unit, dt: float) -> bool:
	var g = sim.nearest_guardian_ahead(unit, float(params["range_cells"]))
	if g == null or sim.guardian_defs[g.def_id].get("fireproof", false):
		return false
	unit.attacking = true   # 공격 중(화면 몸짓·봇 "버티기" 판단이 같이 씀)
	sim.burn_guardian(unit, g, float(params["dps"]) * unit.slow_factor * dt)
	return true
