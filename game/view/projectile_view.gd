class_name ProjectileView
extends Node2D
## 해태 불꽃(임시): 주황 원 + 밝은 속.

var size_px: float


func _draw() -> void:
	draw_circle(Vector2(-size_px * 0.35, 0), size_px * 0.32, Color(1.0, 0.45, 0.1, 0.35))
	draw_circle(Vector2.ZERO, size_px * 0.5, Color("#ff7a1f"))
	draw_circle(Vector2(size_px * 0.1, -size_px * 0.05), size_px * 0.26, Color("#ffe08a"))
