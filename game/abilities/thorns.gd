class_name ThornsAbility
extends Ability
## 수호물 능력(엄나무 가지): 무는 잡귀가 가시에 찔려 다친다 — 초당 dps(불 아님). 두억시니처럼 세게 무는 잡귀일수록 오래 붙어 있지 못한다.
## 피해는 tick_sec마다 모아서 준다(매 틱 주면 맞는 연출이 초당 30번 남).

var _acc := 0.0


static func required_params() -> PackedStringArray:
	return PackedStringArray(["dps", "tick_sec"])


func on_bitten(sim: BattleSim, guardian, spirit, dt: float) -> void:
	_acc += dt
	if _acc >= float(params["tick_sec"]):
		_acc -= float(params["tick_sec"])
		sim.thorn_hit(guardian, spirit, float(params["dps"]) * float(params["tick_sec"]))
