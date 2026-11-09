class_name StealAbility
extends Ability
## 잡귀 능력(야광귀): 부적을 만드는 수호물(부적 걸개)이 있는 칸을 지나갈 때마다 부적 amount를 훔친다(칸마다 한 번).
## 뛰어넘기(leap)와 같이 쓰면 공격수를 넘어 맨 뒤 걸개까지 간다 → 체·장승으로 막아야 함. 민속: 설날 밤 신발을 훔쳐 가는 귀신.

var _done_cols := {}


static func required_params() -> PackedStringArray:
	return PackedStringArray(["amount"])


func tick(sim: BattleSim, unit, _dt: float) -> void:
	var col := int(floor(unit.x))
	if _done_cols.has(col):
		return
	var g = sim.guardian_at(unit.row, col)
	if g != null and sim.is_producer(g):
		_done_cols[col] = true
		sim.steal_talisman(unit, int(params["amount"]), col)
