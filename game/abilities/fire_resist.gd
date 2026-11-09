class_name FireResistAbility
extends Ability
## 잡귀 능력(불가사리): 불(element "fire" — 해태 불꽃)에 맞으면 factor배만 다친다. 민속: 불로도 죽지 않았다는 쇠 먹는 짐승.


static func required_params() -> PackedStringArray:
	return PackedStringArray(["factor"])


func damage_factor(element: String) -> float:
	return float(params["factor"]) if element == "fire" else 1.0
