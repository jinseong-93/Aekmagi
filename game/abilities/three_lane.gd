class_name ThreeLaneAbility
extends Ability
## 잡귀 능력(지하국 대적): 몸이 커서 세 줄을 함께 밟고 온다 — 걷든 물든 위·아래 줄에서 자기 몸 앞에 있는 수호물도
## 초당 (공격력 × side_ratio)로 문다. 막히는 건 자기 줄뿐, 담장도 자기 줄로만 넘는다. 마당 3(2026-11-26).


static func required_params() -> PackedStringArray:
	return PackedStringArray(["side_ratio"])


func tick(sim: BattleSim, unit, dt: float) -> void:
	if unit.stun_left > 0.0:
		return
	for g in sim.side_guardians(unit):
		sim.bite_side(g, unit.dps * float(params["side_ratio"]) * unit.slow_factor * dt)
