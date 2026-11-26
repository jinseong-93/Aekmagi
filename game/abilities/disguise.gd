class_name DisguiseAbility
extends Ability
## 잡귀 능력(구미호): 나올 때부터 둔갑해 있어 수호물이 못 알아본다 — 쏘지 않고 투사체도 지나간다(sim: Spirit.hidden).
## 방상시가 드러내거나, 스스로 수호물을 물기 시작하면 둔갑이 풀린다. 액막이·소금·도깨비 방망이는 둔갑과 상관없이 맞음.
## 마당 3(2026-11-26). 민속: 꼬리 아홉 달린 여우가 사람으로 둔갑해 홀린다.


func tick(sim: BattleSim, unit, _dt: float) -> void:
	if unit.hidden and unit.attacking:
		sim.reveal_spirit(unit)
