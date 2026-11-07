class_name LeapAbility
extends Ability
## 잡귀 능력(혼불): 앞을 막은 수호물을 뛰어넘어 지나간다. 데이터에 blocks_leap가 true인 수호물(장승)에서만 멈춘다.
## 지나간 뒤엔 공격수가 오른쪽만 쏘므로 못 맞힌다 → 혼불이 오는 줄엔 공격수 앞에 장승이 필요하다.


func can_pass(guardian_def: Dictionary) -> bool:
	return not guardian_def.get("blocks_leap", false)
