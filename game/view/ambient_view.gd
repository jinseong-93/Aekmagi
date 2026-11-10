class_name AmbientView
extends Node2D
## 마당의 공기(2026-11-09 화면 생기 — 사용자: "눈에 보이는 ui, 그림 건물 배경 등 … 좀 밋밋한느낌이야" → "진행해줘").
## 마당마다 data/layout.json yards.<마당>.ambient에 적힌 것들이 칸 위를 천천히 떠다닌다(마당 1: 저녁 먼지·낙엽, 마당 2: 반딧불·찬 먼지).
## 그리기만 하고 판정과 무관. 시작부터 이미 떠다니게(preprocess).

static var _dot: ImageTexture


## 가장자리가 부드러운 흰 점(반딧불·먼지·그림자에 같이 씀). 한 번만 구움.
static func soft_dot() -> ImageTexture:
	if _dot == null:
		var n := 32
		var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a))
		_dot = ImageTexture.create_from_image(img)
	return _dot


func setup(emitters: Array, area: Rect2) -> void:
	for e in emitters:
		var p := CPUParticles2D.new()
		p.amount = int(e["amount"])
		p.lifetime = float(e["lifetime"])
		p.preprocess = p.lifetime
		p.position = area.get_center()
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = area.size * 0.5
		p.gravity = Vector2.ZERO
		var v := Vector2(float(e["vel"][0]), float(e["vel"][1]))
		p.direction = v.normalized() if v.length() > 0.0 else Vector2.RIGHT
		p.spread = 35.0
		p.initial_velocity_min = maxf(v.length() - float(e["spread"]), 0.0)
		p.initial_velocity_max = v.length() + float(e["spread"])
		p.texture = soft_dot()
		var s := float(e["size_px"]) / 32.0
		p.scale_amount_min = s * 0.6
		p.scale_amount_max = s * 1.4
		if float(e["spin"]) > 0.0:   # 낙엽: 납작하게 돌며 떨어짐
			p.texture = null
			p.scale_amount_min = float(e["size_px"]) * 0.6
			p.scale_amount_max = float(e["size_px"])
			p.angular_velocity_min = -float(e["spin"]) * 57.3
			p.angular_velocity_max = float(e["spin"]) * 57.3
			p.angle_max = 360.0
		var c := Color.html(e["color"])
		var a := float(e["alpha"])
		var ramp := Gradient.new()
		if bool(e["blink"]):   # 반딧불: 켜졌다 꺼졌다 두 번
			ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.35, 0.55, 0.75, 1.0])
			ramp.colors = PackedColorArray([Color(c, 0), Color(c, a), Color(c, a * 0.15), Color(c, a), Color(c, a * 0.2), Color(c, 0)])
		else:
			ramp.offsets = PackedFloat32Array([0.0, 0.2, 0.8, 1.0])
			ramp.colors = PackedColorArray([Color(c, 0), Color(c, a), Color(c, a), Color(c, 0)])
		p.color_ramp = ramp
		add_child(p)
