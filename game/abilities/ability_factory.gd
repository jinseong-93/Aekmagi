class_name AbilityFactory
extends RefCounted
## data의 abilities 항목 type → 능력 조각 스크립트.
## 새 능력은 abilities/에 파일을 만들고 여기 한 줄 추가한다.

const TYPES := {
	"shoot": preload("res://abilities/shoot.gd"),
	"produce": preload("res://abilities/produce.gd"),
	"slow": preload("res://abilities/slow.gd"),
	"puddle": preload("res://abilities/puddle.gd"),
	"smash": preload("res://abilities/smash.gd"),
	"grow": preload("res://abilities/grow.gd"),
	"split": preload("res://abilities/split.gd"),
	"leap": preload("res://abilities/leap.gd"),
}


static func is_implemented(type_name: String) -> bool:
	return TYPES.has(type_name)


## 빠진 params 이름 목록. 비어 있으면 OK.
static func missing_params(def: Dictionary) -> PackedStringArray:
	var missing := PackedStringArray()
	if not is_implemented(def.get("type", "")):
		return missing
	for key in TYPES[def["type"]].required_params():
		if not def.has(key):
			missing.append(key)
	return missing


static func create(def: Dictionary) -> Ability:
	var type_name: String = def.get("type", "")
	if not is_implemented(type_name):
		push_error("AbilityFactory: 아직 없는 능력 '%s'" % type_name)
		return null
	return TYPES[type_name].new(def)
