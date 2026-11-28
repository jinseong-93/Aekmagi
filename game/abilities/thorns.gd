class_name ThornsAbility
extends Ability
## 수호물 능력(엄나무 가지): 무는 잡귀가 가시에 찔려 다친다(불 아님). 세게 무는 잡귀일수록 크게 되돌려 받는다 —
## 초당 (그 잡귀의 무는 힘 × reflect_ratio)(2026-11-27 사용자: "엄나무·드므 수치·능력 손보기 … 쭊 진행해주고": 전엔 초당 40 고정이라
## 체력 많은 장승과 다를 게 없었음 → 두억시니(무는 힘 70) 전용 벽으로). 감속되어 약하게 물면 덜 되돌려 받는다.
## 피해는 tick_sec마다 모아서 준다(매 틱 주면 맞는 연출이 초당 30번 남).

var _acc := 0.0


static func required_params() -> PackedStringArray:
	return PackedStringArray(["reflect_ratio", "tick_sec"])


func on_bitten(sim: BattleSim, guardian, spirit, dt: float) -> void:
	_acc += dt
	if _acc >= float(params["tick_sec"]):
		_acc -= float(params["tick_sec"])
		var dps: float = spirit.dps * spirit.slow_factor * float(params["reflect_ratio"])
		sim.thorn_hit(guardian, spirit, dps * float(params["tick_sec"]))
