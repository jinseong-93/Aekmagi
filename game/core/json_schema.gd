class_name JsonSchema
extends RefCounted
## JSON Schema(draft 2020-12)의 작은 부분집합 검사기.
## data/*.json 검사용. 지원하지 않는 키워드를 쓰면 오류로 알려
## "스키마에 적었는데 실제로는 검사 안 됨"을 막는다.

const SUPPORTED_KEYWORDS := [
	"type", "required", "properties", "additionalProperties", "items",
	"minItems", "minimum", "exclusiveMinimum", "minLength", "enum", "pattern",
]


## value가 schema를 통과하면 빈 배열, 아니면 "경로: 이유" 문자열 배열을 돌려준다.
static func validate(value: Variant, schema: Dictionary, path: String = "$") -> PackedStringArray:
	var errors := PackedStringArray()
	for key in schema.keys():
		if not SUPPORTED_KEYWORDS.has(key):
			errors.append("%s: 지원하지 않는 스키마 키워드 '%s'" % [path, key])
	if not errors.is_empty():
		return errors

	if schema.has("type") and not _type_matches(value, schema["type"]):
		errors.append("%s: 타입이 %s 이어야 함 (실제 %s)" % [path, schema["type"], type_string(typeof(value))])
		return errors

	if schema.has("enum") and not schema["enum"].has(value):
		errors.append("%s: %s 중 하나여야 함 (실제 %s)" % [path, schema["enum"], value])

	if value is float or value is int:
		if schema.has("minimum") and value < schema["minimum"]:
			errors.append("%s: %s 이상이어야 함 (실제 %s)" % [path, schema["minimum"], value])
		if schema.has("exclusiveMinimum") and value <= schema["exclusiveMinimum"]:
			errors.append("%s: %s 초과여야 함 (실제 %s)" % [path, schema["exclusiveMinimum"], value])

	if value is String:
		if schema.has("minLength") and value.length() < schema["minLength"]:
			errors.append("%s: 글자 수가 %d 이상이어야 함" % [path, schema["minLength"]])
		if schema.has("pattern"):
			var re := RegEx.create_from_string(schema["pattern"])
			if re.search(value) == null:
				errors.append("%s: 형식 '%s'에 맞지 않음 (실제 \"%s\")" % [path, schema["pattern"], value])

	if value is Array:
		if schema.has("minItems") and value.size() < schema["minItems"]:
			errors.append("%s: 항목이 %d개 이상이어야 함" % [path, schema["minItems"]])
		if schema.has("items"):
			for i in value.size():
				errors.append_array(validate(value[i], schema["items"], "%s[%d]" % [path, i]))

	if value is Dictionary:
		for key in schema.get("required", []):
			if not value.has(key):
				errors.append("%s: 필수 항목 '%s' 없음" % [path, key])
		var props: Dictionary = schema.get("properties", {})
		var extra: Variant = schema.get("additionalProperties", true)
		for key in value.keys():
			if props.has(key):
				errors.append_array(validate(value[key], props[key], "%s.%s" % [path, key]))
			elif extra is Dictionary:
				errors.append_array(validate(value[key], extra, "%s.%s" % [path, key]))
			elif extra is bool and extra == false:
				errors.append("%s: 스키마에 없는 항목 '%s'" % [path, key])

	return errors


static func _type_matches(value: Variant, type_name: String) -> bool:
	match type_name:
		"object":
			return value is Dictionary
		"array":
			return value is Array
		"string":
			return value is String
		"boolean":
			return value is bool
		"number":
			return value is float or value is int
		"integer":
			# Godot JSON은 숫자를 모두 float로 읽는다. 소수점 없는 값만 정수로 인정.
			return value is int or (value is float and is_finite(value) and value == floorf(value))
	return false
