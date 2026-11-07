class_name SlowAbility
extends Ability
## 이 수호물의 투사체에 감속을 싣는다(청사초롱의 푸른 빛). 맞은 잡귀는 duration_sec 동안
## 이동·공격 속도가 factor배가 된다. 중첩되지 않는다: 더 강한 감속만 남고 시간은 다시 채워진다.


static func required_params() -> PackedStringArray:
	return PackedStringArray(["factor", "duration_sec"])


func projectile_effect() -> Dictionary:
	return {"slow_factor": params["factor"], "slow_sec": params["duration_sec"]}
