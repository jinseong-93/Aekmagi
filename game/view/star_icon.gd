class_name StarIcon
extends Control
## 별 하나(받음: 금빛 + 먹선, 못 받음: 옅은 빈 별). 글꼴에 ★가 없을 수 있어 직접 그린다.

var earned := false
var px := 48.0


static func make(is_earned: bool, size_px: float) -> StarIcon:
	var s := StarIcon.new()
	s.earned = is_earned
	s.px = size_px
	s.size = Vector2(size_px, size_px)
	s.custom_minimum_size = s.size
	s.pivot_offset = s.size * 0.5
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


static func points(center: Vector2, outer: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		var r := outer if i % 2 == 0 else outer * 0.45
		var a := -PI * 0.5 + i * PI / 5.0
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	return pts


func _draw() -> void:
	var c := Vector2(px * 0.5, px * 0.54)
	var pts := points(c, px * 0.5)
	if earned:
		draw_colored_polygon(pts, UiStyle.GOLD)
		draw_colored_polygon(points(c + Vector2(-px * 0.04, -px * 0.05), px * 0.22), UiStyle.GOLD.lightened(0.45))
	else:
		draw_colored_polygon(pts, Color(0.23, 0.14, 0.09, 0.18))
	var outline := pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Color("#3a2418") if earned else Color(0.23, 0.14, 0.09, 0.45), maxf(2.0, px * 0.06), true)
