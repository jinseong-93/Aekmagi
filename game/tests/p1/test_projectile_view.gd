extends GutTest
## 투사체 그림: (색, 크기)마다 한 장만 구워 같이 쓴다(묶어 그리기 → 그리기 호출 감소, 2026-11-08 성능 측정).
## 투명한 가장자리에 검정이 섞여 어두운 테두리가 생기지 않는다(구울 때 실제로 났던 문제).

func test_same_color_and_size_share_one_texture() -> void:
	var a := ProjectileView.baked(Color("#ff7a1f"), 26.0)
	var b := ProjectileView.baked(Color("#ff7a1f"), 26.0)
	var c := ProjectileView.baked(Color("#7fd0ff"), 26.0)
	assert_same(a, b, "같은 색·크기 = 같은 그림 한 장")
	assert_ne(a, c, "다른 색은 다른 그림")


func test_center_lands_on_node_position() -> void:
	var v := ProjectileView.new()
	v.size_px = 26.0
	v.color = Color("#ff7a1f")
	add_child_autofree(v)
	var img := v.texture.get_image()
	var o := -v.offset
	var center := img.get_pixelv(Vector2i(o))
	assert_almost_eq(center.a, 1.0, 0.01, "노드 위치(원 가운데)는 꽉 찬 색")
	assert_gt(img.get_width(), 26, "꼬리까지 들어가는 크기")


func test_no_dark_fringe() -> void:
	var c := Color("#ff7a1f")
	var img := ProjectileView.baked(c, 26.0).get_image()
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a < 0.5:
				# 반투명·투명 픽셀의 색이 검정 쪽으로 가면 화면에서 섞일 때 어두운 테두리가 생김
				assert_gt(p.r + p.g + p.b, (c.r + c.g + c.b) * 0.8, "(%d,%d) 가장자리 색이 어두움" % [x, y])
				if p.r + p.g + p.b <= (c.r + c.g + c.b) * 0.8:
					return
