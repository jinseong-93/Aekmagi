class_name CountStopAbility
extends Ability
## 수호물 능력(체): 처음 와서 문 잡귀는 체 구멍을 세느라 stun_sec 동안 꼼짝 못 한다(잡귀마다 한 번). 데이터 blocks_leap와 함께 쓰면
## 뛰어넘는 잡귀(야광귀·혼불)도 여기서 멈춘다. 민속: 설날 밤 체를 걸어 두면 야광귀가 구멍을 세다 날이 샌다.

var _counted := {}   # 이미 세게 한 잡귀 uid


static func required_params() -> PackedStringArray:
	return PackedStringArray(["stun_sec"])


func on_bitten(sim: BattleSim, guardian, spirit, _dt: float) -> void:
	if _counted.has(spirit.uid):
		return
	_counted[spirit.uid] = true
	sim.stun_spirit(spirit, float(params["stun_sec"]), guardian)
