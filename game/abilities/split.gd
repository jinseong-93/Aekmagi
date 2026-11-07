class_name SplitAbility
extends Ability
## 잡귀 능력(그슨대): 체력이 (현재 최대 체력의) at_hp_ratio 이하가 되면 사라지며 into 잡귀들로 갈라진다.
## row_offsets: 갈라진 녀석들이 갈 줄(자기 줄 기준, 예: [0, 0, -1, 1] = 같은 줄 둘 + 위·아래 하나씩).


static func required_params() -> PackedStringArray:
	return PackedStringArray(["at_hp_ratio", "into", "row_offsets"])


## 피해를 입을 때만 확인한다. 한 방에 0 아래로 떨어질 큰 피해여도 죽기 전에 먼저 갈라진다(DESIGN "체력 절반에서 분열").
func on_damaged(sim: BattleSim, unit) -> void:
	if unit.hp <= unit.max_hp * float(params["at_hp_ratio"]):
		sim.split_spirit(unit, params["into"], params["row_offsets"])
