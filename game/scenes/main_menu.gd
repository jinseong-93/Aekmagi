extends Control
## M0 빈 첫 화면. 노을빛 마당 색만 깐다. 메뉴는 M4에서.


func _ready() -> void:
	print("Aekmagi boot ok — guardians=%d spirits=%d" % [DataDB.guardians.size(), DataDB.spirits.size()])
