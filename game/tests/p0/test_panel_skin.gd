extends GutTest
## QA: panel_skin_nine_slice — 한지 창 바탕은 9칸 늘이기(귀퉁이 칸 = 그림 크기 × margin_frac)로 그려지고,
## 그림은 네 귀퉁이가 똑같은 대칭이며, 창 안 글자는 단청 띠에서 content_pad_px만큼 떨어진다. 그림이 없으면 단색 상자.

func _skin() -> Dictionary:
	return DataDB.layout["panel_skin"]


func test_panel_uses_texture_with_data_margins() -> void:
	var sb := UiStyle.paper_panel(Color.WHITE)
	assert_true(sb is StyleBoxTexture, "panel_hanji.png가 있으면 그림 창")
	var tex: Texture2D = (sb as StyleBoxTexture).texture
	var m := roundf(tex.get_height() * float(_skin()["margin_frac"]))
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		assert_eq((sb as StyleBoxTexture).get_texture_margin(side), m)


func test_panel_texture_is_symmetric() -> void:
	var img: Image = load(_skin()["texture"]).get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var h := img.get_height()
	assert_eq(w, h, "정사각형")
	var worst := 0.0
	for y in range(0, h, 7):
		for x in range(0, w / 2, 7):
			var a := img.get_pixel(x, y)
			var b := img.get_pixel(w - 1 - x, y)
			var c := img.get_pixel(x, h - 1 - y)
			worst = maxf(worst, maxf(_diff(a, b), _diff(a, c)))
	assert_lt(worst, 0.12, "좌우·상하 대칭(귀퉁이가 다르면 늘렸을 때 어색함)")


func _diff(a: Color, b: Color) -> float:
	return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), maxf(absf(a.b - b.b), absf(a.a - b.a)))


func test_content_pad_clears_band() -> void:
	## 단청 띠 안쪽 끝(그림 크기의 약 11%)보다 여백이 넓어야 글자가 띠에 닿지 않는다.
	var tex: Texture2D = load(_skin()["texture"])
	var band_inner := tex.get_height() * 0.115
	assert_gt(UiStyle.panel_pad(), band_inner + 8.0)


func test_fallback_box_without_texture() -> void:
	var saved: String = _skin()["texture"]
	_skin()["texture"] = "res://assets/ui/__none__.png"
	var sb := UiStyle.paper_panel(Color.RED)
	_skin()["texture"] = saved
	assert_true(sb is StyleBoxFlat, "그림이 없으면 단색 상자(아트 규칙)")
	assert_eq((sb as StyleBoxFlat).bg_color, Color.RED)
