class_name ProjectileView
extends Sprite2D
## 투사체·쏠 때 번쩍·맞은 자리 불꽃: 색 원 + 밝은 속 + 꼬리.
## 모양은 원 3개지만, 매번 그리지 않고 (색, 크기)마다 한 번만 그림 한 장으로 구워 모두가 같이 쓴다.
## 같은 그림을 쓰는 것끼리는 엔진이 묶어서 한 번에 그린다(2026-11-08 성능 측정: 원 3개씩 그리면 투사체 1개 = 그리기 호출 3번).
## 쓰는 법은 그대로: new() → size_px·color 정하고 → add_child.

var size_px: float
var color := Color("#ff7a1f")
var tail := false   # 날아가는 투사체만: 뒤로 옅어지는 긴 꼬리(2026-11-09 화면 생기). 번쩍·불꽃은 둥글게

static var _cache := {}   # "색|크기" → ImageTexture


func _ready() -> void:
	texture = baked(color, size_px, tail)
	centered = false
	offset = -origin_px(size_px, tail)


## 그림 속에서 원 가운데(노드 위치에 오는 점)의 좌표.
static func origin_px(size: float, with_tail: bool = false) -> Vector2:
	return Vector2(ceilf(size * (1.65 if with_tail else 0.67)) + 1.0, ceilf(size * 0.5) + 1.0)


static func baked(c: Color, size: float, with_tail: bool = false) -> ImageTexture:
	var key := "%s|%.2f|%s" % [c.to_html(), size, with_tail]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_bake_image(c, size, with_tail))
	return _cache[key]


## 예전 _draw()와 같은 원 3개를 픽셀로: 꼬리(옅게) → 몸 → 밝은 속. 가장자리는 0.5px 부드럽게(계단 방지).
static func _bake_image(c: Color, size: float, with_tail: bool = false) -> Image:
	var o := origin_px(size, with_tail)
	var w := int(o.x + ceilf(size * 0.5) + 2.0)
	var h := int(o.y * 2.0)
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var circles := []
	if with_tail:   # 꼬리: 뒤로 갈수록 작고 옅은 원 6개(불꽃이 지나간 자국)
		for i in range(6, 0, -1):
			circles.append([Vector2(-size * 0.2 * i, 0.0), size * 0.42 * (1.0 - 0.13 * i), Color(c.lightened(0.15), 0.5 * (1.0 - i / 7.0))])
	circles += [
		[Vector2(-size * 0.35, 0.0), size * 0.32, Color(c, 0.35)],
		[Vector2.ZERO, size * 0.5, c],
		[Vector2(size * 0.1, -size * 0.05), size * 0.26, c.lightened(0.55)],
	]
	for y in h:
		for x in w:
			var p := Vector2(x + 0.5, y + 0.5) - o
			var out := Color(c, 0.0)   # 투명한 곳도 색은 몸 색으로(검정이면 화면에서 섞일 때 가장자리가 어둡게 번짐)
			for ci in circles:
				var cover := clampf(ci[1] - p.distance_to(ci[0]) + 0.5, 0.0, 1.0)
				if cover <= 0.0:
					continue
				var src: Color = ci[2]
				var a: float = src.a * cover
				# 위에 덮기(over), 곱해지지 않은 색으로 저장
				var na := a + out.a * (1.0 - a)
				if na > 0.0:
					out = Color((src.r * a + out.r * out.a * (1.0 - a)) / na, (src.g * a + out.g * out.a * (1.0 - a)) / na,
						(src.b * a + out.b * out.a * (1.0 - a)) / na, na)
			img.set_pixel(x, y, out)
	return img
