class_name EmergencyTalismanView
extends Control
## 담장의 비상 부적(줄마다 1장). 글자 대신 진짜 부적처럼: 노란 종이 + 붉은 이중 테두리 + 붓 획 + 아래 붉은 도장.
## 2026-11-08 사용자가 "왼쪽 끝에 비상은 뭐야?" — "비상" 글자 네모로는 무엇인지 안 읽혀서 바꿈.
## 크기·색은 layout.json "emergency_mark". 쓴 뒤 흐려지는 건 battle_view가 modulate로.

var cfg: Dictionary


func setup(config: Dictionary) -> void:
	cfg = config
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(float(cfg["w"]), float(cfg["h"]))
	pivot_offset = size * 0.5


func _draw() -> void:
	var paper := Color.html(cfg["paper"])
	var ink := Color.html(cfg["ink"])
	var w := size.x
	var h := size.y
	# 그림자 → 종이(가장자리 살짝 진하게)
	draw_rect(Rect2(Vector2(3, 4), size), Color(0, 0, 0, 0.25))
	draw_rect(Rect2(Vector2.ZERO, size), paper.darkened(0.12))
	draw_rect(Rect2(Vector2(2, 2), size - Vector2(4, 4)), paper)
	# 붉은 이중 테두리
	draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), ink, false, 3.0)
	draw_rect(Rect2(Vector2(9, 9), size - Vector2(18, 18)), Color(ink, 0.8), false, 1.5)
	# 위: 가로 붓 획 + 짧은 세로 획 셋(부적 머리 모양 — 글자는 아님)
	var top := h * 0.2
	draw_line(Vector2(w * 0.24, top), Vector2(w * 0.76, top), ink, 4.0, true)
	for i in 3:
		var x := w * (0.34 + 0.16 * i)
		draw_line(Vector2(x, top - h * 0.06), Vector2(x, top + h * 0.05), ink, 3.0, true)
	# 가운데: 위에서 아래로 내려오는 굽이친 붓 줄기 + 양옆 갈고리
	var pts := PackedVector2Array()
	var n := 12
	for i in n + 1:
		var t := float(i) / n
		pts.append(Vector2(w * 0.5 + sin(t * TAU * 1.5) * w * 0.12, lerpf(h * 0.3, h * 0.66, t)))
	draw_polyline(pts, ink, 3.0, true)
	for i in 3:
		var y := lerpf(h * 0.36, h * 0.6, i / 2.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		draw_line(Vector2(w * 0.5, y), Vector2(w * 0.5 + side * w * 0.2, y + h * 0.04), ink, 2.5, true)
	# 아래: 붉은 네모 도장(속은 종이색 획)
	var s := w * 0.36
	var seal := Rect2(Vector2((w - s) * 0.5, h * 0.72), Vector2(s, s))
	draw_rect(seal, ink)
	draw_rect(seal.grow(-s * 0.18), paper, false, 2.0)
	draw_line(seal.get_center() - Vector2(0, s * 0.22), seal.get_center() + Vector2(0, s * 0.22), paper, 2.0)
