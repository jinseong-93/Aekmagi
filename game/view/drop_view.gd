class_name DropView
extends Node2D
## 부적 한 장(임시): 노란 종이에 붉은 테두리와 "부" 글자. 원점 = 가운데.

var size_px: float


func setup(px: float) -> void:
	size_px = px


func _draw() -> void:
	var w := size_px * 0.68
	var h := size_px
	var r := Rect2(-w * 0.5, -h * 0.5, w, h)
	draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.25))
	draw_rect(r, Color("#f3d66b"))
	draw_rect(r.grow(-5), Color("#b8322a"), false, 3.0)
	var fs := int(size_px * 0.42)
	var text_w := UiStyle.FONT.get_string_size("부", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_string(UiStyle.FONT, Vector2(-text_w * 0.5, fs * 0.36), "부", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#b8322a"))
