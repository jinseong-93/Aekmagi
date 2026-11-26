class_name MirrorAbility
extends Ability
## 수호물 능력(드므): 같은 줄 앞 range_cells 안으로 다가온 불 뿜는 잡귀(화마)가 물에 비친 제 얼굴에 놀라 stun_sec 동안
## 꼼짝 못 한다(잡귀마다 한 번). 공격은 없다 — 그동안 다른 수호물이 깎는다. 데이터 fireproof와 함께: 불에 안 탐.
## 마당 3(2026-11-26). 민속: 궁궐 건물 앞 드므 — 불귀신이 물에 비친 제 모습에 놀라 달아난다.

var _scared := {}


static func required_params() -> PackedStringArray:
	return PackedStringArray(["range_cells", "stun_sec"])


func tick(sim: BattleSim, unit, _dt: float) -> void:
	var max_x: float = unit.center_x() + float(params["range_cells"])
	for s in sim.spirits:
		if not s.alive or s.row != unit.row or _scared.has(s.uid) or s.x <= unit.center_x() or s.x > max_x:
			continue
		if _breathes_fire(sim, s):
			_scared[s.uid] = true
			sim.mirror_scare(s, unit, float(params["stun_sec"]))


static func _breathes_fire(sim: BattleSim, s) -> bool:
	for a in sim.spirit_defs[s.def_id].get("abilities", []):
		if a["type"] == "fire_breath":
			return true
	return false
