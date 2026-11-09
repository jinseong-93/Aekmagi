class_name SimFactory
extends RefCounted
## 테스트용 BattleSim 만들기. 실제 data를 쓰되, 스테이지만 테스트에 맞게 바꿀 수 있다.


## spawns가 비어 있으면 먼 미래에 하나를 둬서 "모두 등장 + 잡귀 0 = 승리"가 바로 나지 않게 한다.
static func make(spawns: Array = [], cards: Array = ["talisman_stand", "haetae"]) -> BattleSim:
	var defs := DataLoader.load_all()
	if spawns.is_empty():
		spawns = [{"time": 99999.0, "lane": 0, "spirit": "egg_ghost"}]
	var stage := {"id": "stage_test", "name": "test", "seed": 7, "cards": cards, "big_waves": [], "spawns": spawns}
	return BattleSim.new(defs, stage)


## 카드는 사람이 기본으로 받는 추천 카드(카드가 loadout_max보다 많은 판) — 봇도 사람과 같은 손패로 잰다.
static func make_stage(stage_id: String, seed_value: int = -1) -> BattleSim:
	var defs := DataLoader.load_all()
	var st: Dictionary = defs["stages"][stage_id].duplicate()
	st["cards"] = DataLoader.recommend_loadout(st, defs["guardians"], defs["spirits"], int(defs["balance"]["loadout_max"]))
	return BattleSim.new(defs, st, seed_value)


## 잡귀를 원하는 위치에 바로 놓는다(테스트 준비용).
static func put_spirit(sim: BattleSim, spirit_id: String, row: int, x: float) -> BattleSim.Spirit:
	sim._spawn_spirit(spirit_id, row)
	var s: BattleSim.Spirit = sim.spirits.back()
	s.x = x
	s.prev_x = x
	return s


static func run_seconds(sim: BattleSim, seconds: float) -> void:
	for i in int(round(seconds / sim.dt)):
		sim.tick()
