class_name MirrorAbility
extends Ability
## 수호물 능력(드므): 같은 줄 앞 range_cells 안의 불 뿜는 잡귀(화마)가 물에 비친 제 얼굴에 놀라 stun_sec 동안 꼼짝 못 한다.
## 범위 안에 있는 동안 repeat_sec마다 다시 놀란다(2026-11-26 사용자: "1번이랑 2번 진행해줘" — 전엔 2.5칸·한 번뿐이라
## 화마가 벽 두 칸 앞에서 불을 뿜으면 드므가 닿지 않았음). 공격은 없다 — 그동안 다른 수호물이 깎는다. 데이터 fireproof와 함께: 불에 안 탐.
## 마당 3(2026-11-26). 민속: 궁궐 건물 앞 드므 — 불귀신이 물에 비친 제 모습에 놀라 달아난다.

var _next := {}   # 잡귀 uid → 다시 놀랄 수 있는 판 시각


static func required_params() -> PackedStringArray:
	return PackedStringArray(["range_cells", "stun_sec", "repeat_sec"])


func tick(sim: BattleSim, unit, _dt: float) -> void:
	var max_x: float = unit.center_x() + float(params["range_cells"])
	for s in sim.spirits:
		if not s.alive or s.row != unit.row or s.x <= unit.center_x() or s.x > max_x:
			continue
		if sim.time_sec < float(_next.get(s.uid, -1.0)) or not _breathes_fire(sim, s):
			continue
		_next[s.uid] = sim.time_sec + float(params["repeat_sec"])
		sim.mirror_scare(s, unit, float(params["stun_sec"]))


static func _breathes_fire(sim: BattleSim, s) -> bool:
	for a in sim.spirit_defs[s.def_id].get("abilities", []):
		if a["type"] == "fire_breath":
			return true
	return false
