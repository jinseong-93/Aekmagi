class_name DisguiseAbility
extends Ability
## 잡귀 능력(구미호): 나올 때부터 둔갑해 있어 수호물이 못 알아본다 — 쏘지 않고 투사체도 지나가며, 사람인 척 수호물을
## 그냥 지나쳐 담장으로 간다(2026-11-26: 전엔 벽에 막혀 물면 스스로 드러나 방상시가 필요 없었음). 방상시가 드러내야 막히고 맞는다.
## 액막이·소금·도깨비 방망이는 둔갑과 상관없이 맞음. (물기 시작하면 드러나는 규칙은 남겨 둠 — 드러난 뒤 다시 둔갑하는 일은 없음)
## 마당 3(2026-11-26). 민속: 꼬리 아홉 달린 여우가 사람으로 둔갑해 홀린다.


func tick(sim: BattleSim, unit, _dt: float) -> void:
	if unit.hidden and unit.attacking:
		sim.reveal_spirit(unit)
