class_name Ability
extends RefCounted
## 능력 조각의 바탕(수호물·잡귀 공용). 수치는 data의 abilities 항목(params)에서만 온다.
## core/battle_sim.gd가 고정 틱마다 tick()을 부른다. 화면·노드를 참조하지 않는다.

var params: Dictionary


func _init(p: Dictionary) -> void:
	params = p


## 이 능력이 data에서 꼭 받아야 하는 항목. 하위 클래스가 덮어쓴다.
static func required_params() -> PackedStringArray:
	return PackedStringArray()


## unit은 BattleSim.Guardian 또는 BattleSim.Spirit.
func tick(_sim: BattleSim, _unit, _dt: float) -> void:
	pass


## (잡귀) 피해를 입은 직후. 죽음 판정보다 먼저 불린다(예: 분열은 한 방에 죽을 피해여도 먼저 갈라짐).
func on_damaged(_sim: BattleSim, _unit) -> void:
	pass


## (잡귀) 이 수호물을 막히지 않고 지나갈 수 있나(뛰어넘기 등). 기본은 못 지나감.
func can_pass(_guardian_def: Dictionary) -> bool:
	return false


## (수호물) 잡귀가 이 수호물을 무는 틱마다(엄나무 가시·체). 마당 2(2026-11-09).
func on_bitten(_sim: BattleSim, _guardian, _spirit, _dt: float) -> void:
	pass


## (잡귀) 받는 피해 배수. element: 투사체 속성("fire" 등, 없으면 ""). 불가사리는 불에 덜 다침.
func damage_factor(_element: String) -> float:
	return 1.0


## (잡귀) 물던 수호물을 부숴 먹었을 때(불가사리 커지기).
func on_ate_guardian(_sim: BattleSim, _spirit) -> void:
	pass


## 이 유닛이 쏘는 투사체에 실을 효과(예: 감속). 없으면 빈 Dictionary.
func projectile_effect() -> Dictionary:
	return {}


# --- 마당 3(2026-11-26) ---

## (잡귀) 이번 틱 걷기 전에: true면 제자리에 선다(화마가 멀리서 불을 뿜는 동안). 물기 판정보다 먼저.
func holds_position(_sim: BattleSim, _unit, _dt: float) -> bool:
	return false


## (잡귀) 수호물을 무는 틱마다(역신의 병 옮기기·대적의 세 줄 물기).
func on_bite(_sim: BattleSim, _spirit, _guardian, _dt: float) -> void:
	pass
