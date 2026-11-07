class_name Ability
extends RefCounted
## 수호물 능력 조각의 바탕. 수치는 data의 abilities 항목(params)에서만 온다.
## core/battle_sim.gd가 고정 틱마다 tick()을 부른다. 화면·노드를 참조하지 않는다.

var params: Dictionary


func _init(p: Dictionary) -> void:
	params = p


## 이 능력이 data에서 꼭 받아야 하는 항목. 하위 클래스가 덮어쓴다.
static func required_params() -> PackedStringArray:
	return PackedStringArray()


func tick(_sim: BattleSim, _unit: BattleSim.Guardian, _dt: float) -> void:
	pass
