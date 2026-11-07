extends Node
## 게임 수치 창고. data/*.json을 시작할 때 한 번 읽어 둔다.
## 수치는 여기서만 꺼내 쓴다(코드에 매직 넘버 금지).

var balance: Dictionary = {}
var guardians: Dictionary = {}  # id → Dictionary
var spirits: Dictionary = {}    # id → Dictionary


func _ready() -> void:
	reload()


func reload() -> void:
	for path in DataLoader.list_data_files():
		for e in DataLoader.validate_file(path):
			push_error("DataDB: " + e)
	balance = _load_dict("res://data/balance.json")
	guardians = _index_by_id(_load_dict("res://data/guardians.json").get("guardians", []))
	spirits = _index_by_id(_load_dict("res://data/spirits.json").get("spirits", []))


func get_guardian(id: String) -> Dictionary:
	return guardians.get(id, {})


func get_spirit(id: String) -> Dictionary:
	return spirits.get(id, {})


func _load_dict(path: String) -> Dictionary:
	var errors := PackedStringArray()
	var data: Variant = DataLoader.load_json(path, errors)
	for e in errors:
		push_error("DataDB: " + e)
	return data if data is Dictionary else {}


func _index_by_id(list: Array) -> Dictionary:
	var out := {}
	for entry in list:
		out[entry["id"]] = entry
	return out
