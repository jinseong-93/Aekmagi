extends Node
## 게임 수치 창고. data/*.json을 시작할 때 한 번 읽어 둔다.
## 수치는 여기서만 꺼내 쓴다(코드에 매직 넘버 금지). 읽기 자체는 core/data_loader.gd가 한다.

var all: Dictionary = {}
var balance: Dictionary = {}
var layout: Dictionary = {}
var guardians: Dictionary = {}  # id → Dictionary
var spirits: Dictionary = {}    # id → Dictionary
var stages: Dictionary = {}     # id → Dictionary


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


func get_guardian(id: String) -> Dictionary:
	return guardians.get(id, {})


func get_spirit(id: String) -> Dictionary:
	return spirits.get(id, {})


func get_stage(id: String) -> Dictionary:
	return stages.get(id, {})
