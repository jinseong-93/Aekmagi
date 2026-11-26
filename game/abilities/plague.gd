class_name PlagueAbility
extends Ability
## 잡귀 능력(역신): 문 수호물을 병들게 한다 — sick_sec 동안 공격이 factor배로 느려지고, 병은 옆 칸 수호물에게 번진다
## (번지기는 sim._tick_sickness, 수치 balance.sickness). 처용탈 둘레(3×3)에선 안 걸리고 낫는다. 마당 3(2026-11-26).


static func required_params() -> PackedStringArray:
	return PackedStringArray(["sick_sec", "factor"])


func on_bite(sim: BattleSim, _spirit, guardian, _dt: float) -> void:
	sim.infect_guardian(guardian, float(params["sick_sec"]), float(params["factor"]))
