class_name WardAbility
extends Ability
## 수호물 능력(처용탈): 둘레 3×3 수호물은 역신의 병에 걸리지 않고 걸린 병도 낫는다(sim.is_warded가 이 능력을 찾음).
## 병을 옮기는 잡귀(역신)가 처용탈을 물면 knockback_cells만큼 뒤로 물러나고 stun_sec 동안 멈춘다.
## 마당 3(2026-11-26). 민속: 역신이 처용의 너그러움에 감복해 "처용의 얼굴을 그린 문에는 들어가지 않겠다"고 맹세했다.


static func required_params() -> PackedStringArray:
	return PackedStringArray(["knockback_cells", "stun_sec"])


func on_bitten(sim: BattleSim, guardian, spirit, _dt: float) -> void:
	for a in sim.spirit_defs[spirit.def_id].get("abilities", []):
		if a["type"] == "plague":
			sim.ward_repel(guardian, spirit, float(params["knockback_cells"]), float(params["stun_sec"]))
			return
