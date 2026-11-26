class_name RevealAbility
extends Ability
## 수호물 능력(방상시): 네 눈으로 둔갑을 꿰뚫는다 — 자기 줄 앞(오른쪽) range_cells 안의 둔갑한 잡귀(구미호)를 드러내
## 다른 수호물이 맞힐 수 있게 한다. 마당 3(2026-11-26). 민속: 궁중 나례에서 네 눈 탈을 쓰고 잡귀를 쫓던 방상시.


static func required_params() -> PackedStringArray:
	return PackedStringArray(["range_cells"])


func tick(sim: BattleSim, unit, _dt: float) -> void:
	var max_x: float = unit.center_x() + float(params["range_cells"])
	for s in sim.spirits:
		if s.alive and s.hidden and s.row == unit.row and s.x > unit.center_x() - 0.5 and s.x <= max_x:
			sim.reveal_spirit(s)
