class_name DefeatHint
extends RefCounted
## 졌을 때 "왜 졌는지" 한 줄(2026-11-11 사용자: "진행하자" — 벽 없이 공격수부터 놓으면 2판부터 지는데 패배 화면이 이유를 안 알려 줬음).
## 판 기록(sim)만 보고 고른다 — 화면·노드를 참조하지 않음. 글과 순서는 balance.json defeat_hints(위에 있을수록 먼저).
##   no_counter    : 담장을 넘은 잡귀를 푸는 수호물(spirits.countered_by)을 들고 왔는데 뚫린 줄에 한 번도 안 놓음
##   no_wall       : 뚫린 줄에 벽(버티는 수호물)을 한 번도 안 놓음
##   amakki_unused : 액막이가 남아 있었음
##   no_shooter    : 뚫린 줄에 공격하는 수호물을 한 번도 안 놓음
##   few_producers : 부적 걸개를 min_producers개보다 적게 놓음
##   default       : 위에 아무것도 안 걸림
## 글 안의 {spirit}·{guardian}은 이름으로 바뀐다.

const WALL_ABILITIES := ["thorns", "count_stop"]   # 능력이 없거나(장승) 이것만 가진 수호물이 벽


## 돌려주는 것: {"type": String, "text": String}. 진 판이 아니면 빈 Dictionary.
static func pick(sim: BattleSim) -> Dictionary:
	if sim.result != BattleSim.Result.LOST:
		return {}
	var placed: Dictionary = sim.placed_by_row.get(sim.breached_row, {})
	var cards: Array = sim.stage["cards"]
	for rule in sim.balance["defeat_hints"]:
		var guardian := ""
		match rule["type"]:
			"no_counter":
				guardian = _missing_counter(sim, cards, placed)
				if guardian == "":
					continue
			"no_wall":
				guardian = _first_card(sim, cards, "wall")
				if guardian == "" or _placed_any(sim, placed, "wall"):
					continue
			"amakki_unused":
				if sim.amakki_left <= 0:
					continue
			"no_shooter":
				guardian = _first_card(sim, cards, "shooter")
				if guardian == "" or _placed_any(sim, placed, "shooter"):
					continue
			"few_producers":
				guardian = _first_card(sim, cards, "producer")
				if guardian == "" or _placed_total(sim, "producer") >= int(rule["min_producers"]):
					continue
			"default":
				pass
			_:
				continue
		var spirit_name: String = sim.spirit_defs.get(sim.breached_by, {}).get("name", "")
		var guardian_name: String = sim.guardian_defs.get(guardian, {}).get("name", "")
		return {"type": rule["type"], "text": str(rule["text"]).replace("{spirit}", spirit_name).replace("{guardian}", guardian_name)}
	return {}


## 넘은 잡귀를 푸는 카드 중 이 판에 들고 온 첫 카드 — 그 줄에 푸는 카드를 하나라도 놓았으면 "".
static func _missing_counter(sim: BattleSim, cards: Array, placed: Dictionary) -> String:
	var counters: Array = sim.spirit_defs.get(sim.breached_by, {}).get("countered_by", [])
	var have := ""
	for id in counters:
		if placed.has(id):
			return ""
		if have == "" and cards.has(id):
			have = id
	return have


## kind: "wall"(능력이 없거나 WALL_ABILITIES만) | "shooter"(shoot) | "producer"(produce)
static func is_kind(def: Dictionary, kind: String) -> bool:
	match kind:
		"wall":
			for a in def["abilities"]:
				if not WALL_ABILITIES.has(a["type"]):
					return false
			return true
		"shooter":
			return _has(def, "shoot")
		"producer":
			return _has(def, "produce")
	return false


static func _has(def: Dictionary, type: String) -> bool:
	for a in def["abilities"]:
		if a["type"] == type:
			return true
	return false


static func _first_card(sim: BattleSim, cards: Array, kind: String) -> String:
	for id in cards:
		if is_kind(sim.guardian_defs[id], kind):
			return id
	return ""


static func _placed_any(sim: BattleSim, placed: Dictionary, kind: String) -> bool:
	for id in placed:
		if is_kind(sim.guardian_defs[id], kind):
			return true
	return false


static func _placed_total(sim: BattleSim, kind: String) -> int:
	var n := 0
	for row in sim.placed_by_row:
		for id in sim.placed_by_row[row]:
			if is_kind(sim.guardian_defs[id], kind):
				n += int(sim.placed_by_row[row][id])
	return n
