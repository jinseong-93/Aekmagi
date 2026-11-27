class_name RevealAbility
extends Ability
## 수호물 능력(방상시): 네 눈으로 둔갑을 꿰뚫는다 — 자기 줄과 위아래 row_span줄 앞(오른쪽) range_cells 안의 둔갑한 잡귀(구미호)를
## 드러내 다른 수호물이 막고 맞힐 수 있게 한다. 마당 3(2026-11-26). 민속: 궁중 나례에서 네 눈 탈을 쓰고 잡귀를 쫓던 방상시.
## 2026-11-27 row_span(사용자: "구미호가 사람에게 억울하지 않은지 … 보완이 필요할것 같긴한데"): 자기 줄만 보면 여러 줄에서
## 한꺼번에 오는 구미호에 다시 놓기가 못 따라갔음 → 위아래 한 줄씩까지(둘이면 다섯 줄).


static func required_params() -> PackedStringArray:
	return PackedStringArray(["range_cells", "row_span"])


func tick(sim: BattleSim, unit, _dt: float) -> void:
	var max_x: float = unit.center_x() + float(params["range_cells"])
	var span := int(params["row_span"])
	for s in sim.spirits:
		if s.alive and s.hidden and absi(s.row - unit.row) <= span and s.x > unit.center_x() - 0.5 and s.x <= max_x:
			sim.reveal_spirit(s)
