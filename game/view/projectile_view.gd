class_name ProjectileView
extends Node2D
## 투사체(임시): 색 원 + 밝은 속 + 꼬리. 색은 layout.json의 projectile_colors(쏜 수호물별).

var size_px: float
var color := Color("#ff7a1f")


func _draw() -> void:
	draw_circle(Vector2(-size_px * 0.35, 0), size_px * 0.32, Color(color, 0.35))
	draw_circle(Vector2.ZERO, size_px * 0.5, color)
	draw_circle(Vector2(size_px * 0.1, -size_px * 0.05), size_px * 0.26, color.lightened(0.55))
