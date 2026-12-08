extends Node
## 화면 사이를 오가는 현재 판 정보(어느 스테이지, 고른 카드). 전투 계산은 core/가 한다.

var current_stage_id: String = ""
var selected_cards: PackedStringArray = []
var ending_credits_only := false   # 끝맺음 화면을 만든 사람(크레딧)부터 — 첫 화면 "만든 사람" 버튼
var fast_forward := false   # 빨리 감기 켜 둔 채로 다음 판에 가도 그대로(앱을 끄면 꺼짐)


func start_stage(stage_id: String, cards: PackedStringArray) -> void:
	current_stage_id = stage_id
	selected_cards = cards


const BATTLE_SCENE := "res://scenes/battle.tscn"
const LOADOUT_SCENE := "res://scenes/loadout.tscn"
const STAGE_SELECT_SCENE := "res://scenes/stage_select.tscn"


## 이 스테이지에 들어갈 준비를 하고, 갈 장면 경로를 돌려준다. 스테이지에 들어가는 길(마당 고르기·결과 창의 "다음 마당")은
## 모두 여기를 거친다. 카드가 loadout_max보다 많으면 출진 준비(카드는 거기서 고름), 아니면 그 스테이지 카드 전부로 바로 전투.
## (2026-11-11: "다음 마당"이 스테이지 id만 바꾸고 앞 판 카드를 그대로 들고 가서, 1판을 지키고 넘어간 2판에 장승이 없었음)
func begin_stage(stage_id: String) -> String:
	if not Store.can_play(stage_id):
		return STAGE_SELECT_SCENE   # 체험판에서 잠긴 판(2026-12-08) — 마당 고르기로(거기서 "전체 열기")
	var cards: Array = DataDB.get_stage(stage_id)["cards"]
	if cards.size() > int(DataDB.balance["loadout_max"]):
		start_stage(stage_id, PackedStringArray())
		return LOADOUT_SCENE
	start_stage(stage_id, PackedStringArray(cards))
	return BATTLE_SCENE


## 꺼지기 전에 하던 판으로 바로 돌아감(첫 화면의 "다시 하기"). 그때 들고 간 카드가 그 판 카드 안에 있으면 그대로,
## 아니면(데이터가 바뀌었으면) 평소처럼 들어가는 길로.
func resume_stage(stage_id: String, cards: Array) -> String:
	if not Store.can_play(stage_id):
		return STAGE_SELECT_SCENE
	var stage_cards: Array = DataDB.get_stage(stage_id)["cards"]
	var ok := not cards.is_empty() and cards.size() <= int(DataDB.balance["loadout_max"])
	for c in cards:
		ok = ok and stage_cards.has(c)
	if not ok:
		return begin_stage(stage_id)
	start_stage(stage_id, PackedStringArray(cards))
	return BATTLE_SCENE


func clear() -> void:
	current_stage_id = ""
	selected_cards = PackedStringArray()


## 그 마당에서 모은 별 / 받을 수 있는 별(도전 판은 별이 없음).
func yard_stars(yard: String) -> Vector2i:
	var n: int = DataDB.balance["stars"].size()
	var got := 0
	var total := 0
	for id in DataDB.stage_order:
		if str(DataDB.get_stage(id).get("yard", "folk")) != yard:
			continue
		total += n
		for b in SaveManager.get_stars(id, n):
			got += int(bool(b))
	return Vector2i(got, total)


## 도전 판이 열렸는지: 그 마당을 모두 지켰고(마지막 판), 그 마당에서 별을 stars_required개 이상 모았을 때(2026-11-26 사용자: "도전 판 열기").
func challenge_open(stage_id: String) -> bool:
	var st := DataDB.get_stage(stage_id)
	var yard := str(st.get("yard", "folk"))
	var last := ""
	for id in DataDB.stage_order:
		if str(DataDB.get_stage(id).get("yard", "folk")) == yard:
			last = id
	return last != "" and SaveManager.is_cleared(last) and yard_stars(yard).x >= int(st["challenge"]["stars_required"])
