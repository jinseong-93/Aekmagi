extends Node
## 게임 수치 창고. data/*.json을 시작할 때 한 번 읽어 둔다.
## 수치는 여기서만 꺼내 쓴다(코드에 매직 넘버 금지). 읽기 자체는 core/data_loader.gd가 한다.

var all: Dictionary = {}
var balance: Dictionary = {}
var layout: Dictionary = {}
var guardians: Dictionary = {}  # id → Dictionary
var spirits: Dictionary = {}    # id → Dictionary
var stages: Dictionary = {}     # id → Dictionary
var tutorial: Dictionary = {}   # data/tutorial.json (첫 스테이지 안내)
var stage_order: Array = []     # ["stage_01", "stage_02", …]
var challenge_order: Array = []  # ["challenge_01", …] 별로 여는 도전 판(차례에는 없음)


func _ready() -> void:
	reload()


func reload() -> void:
	for path in DataLoader.list_data_files():
		for e in DataLoader.validate_file(path):
			push_error("DataDB: " + e)
	all = DataLoader.load_all()
	balance = all["balance"]
	layout = all["layout"]
	guardians = all["guardians"]
	spirits = all["spirits"]
	stages = all["stages"]
	tutorial = all["tutorial"]
	stage_order = all["stage_order"]
	challenge_order = all["challenge_order"]


func get_guardian(id: String) -> Dictionary:
	return guardians.get(id, {})


func get_spirit(id: String) -> Dictionary:
	return spirits.get(id, {})


func get_stage(id: String) -> Dictionary:
	return stages.get(id, {})


## 다음 스테이지 id. 마지막이면 "".
func next_stage_id(id: String) -> String:
	var i := stage_order.find(id)
	return stage_order[i + 1] if i >= 0 and i + 1 < stage_order.size() else ""


## 그 마당의 도전 판 id(없으면 "").
func challenge_of_yard(yard: String) -> String:
	for id in challenge_order:
		if str(stages[id].get("yard", "folk")) == yard:
			return id
	return ""
