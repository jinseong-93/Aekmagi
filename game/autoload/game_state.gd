extends Node
## 화면 사이를 오가는 현재 판 정보(어느 스테이지, 고른 카드). 전투 계산은 core/가 한다.

var current_stage_id: String = ""
var selected_cards: PackedStringArray = []
var fast_forward := false   # 빨리 감기 켜 둔 채로 다음 판에 가도 그대로(앱을 끄면 꺼짐)


func start_stage(stage_id: String, cards: PackedStringArray) -> void:
	current_stage_id = stage_id
	selected_cards = cards


func clear() -> void:
	current_stage_id = ""
	selected_cards = PackedStringArray()
