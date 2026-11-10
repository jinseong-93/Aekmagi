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


## QA: card_skin_frame — 카드바 카드는 나무 틀 그림 + 틀 안 진한 바탕(갈색 캐릭터가 묻히지 않게)이고,
## 고른 카드만 금빛 테두리가 그림 위에 보이며, 틀 그림이 없으면 단색 상자다.
func _card() -> CardView:
	var c := CardView.new()
	add_child_autofree(c)
	var sz: Dictionary = DataDB.layout["card_size_px"]
	c.setup("haetae", DataDB.guardians["haetae"], Color.RED, Vector2(sz["w"], sz["h"]))
	return c


func test_card_uses_frame_and_dark_fill() -> void:
	var c := _card()
	assert_not_null(c._skin, "card_frame.png가 있으면 틀 그림")
	assert_eq(c._bg.get_theme_stylebox("panel"), c._skin)
	if DataDB.layout["card_skin"]["dark_center"]:
		assert_not_null(c._fill)
		assert_gt(c._fill.position.x, 0.0, "진한 바탕은 틀 안쪽에만")
		assert_lt(c._fill.size.x, c.size.x)


func test_card_selected_gold_on_top() -> void:
	var c := _card()
	c.refresh(0.0, true, false)
	assert_false(c._sel.visible)
	c.refresh(0.0, true, true)
	assert_true(c._sel.visible, "고르면 금빛 테두리")
	assert_eq(c._sel.get_parent(), c)
	assert_gt(c._sel.get_index(), c._cost.get_index(), "금빛 테두리는 그림·비용 위")


func test_card_fallback_without_frame() -> void:
	var skin: Dictionary = DataDB.layout["card_skin"]
	var saved: String = skin["texture"]
	skin["texture"] = "res://assets/ui/__none__.png"
	var c := _card()
	skin["texture"] = saved
	assert_null(c._skin)
	assert_true(c._bg.get_theme_stylebox("panel") is StyleBoxFlat, "그림이 없으면 단색 상자(아트 규칙)")


## QA: button_skin_gold — 금빛 주요 버튼은 구름 무늬 판 그림(양 끝만 고정, 좌우 대칭)이고 눌림·올림은 밝기만 바뀌며,
## 그림 여백 때문에 버튼이 정한 크기보다 커지지 않는다. 다른 색 버튼과 그림이 없을 때는 단색 상자.
func test_gold_button_uses_skin() -> void:
	var b := Hud.make_button("다음 마당", UiStyle.GOLD)
	add_child_autofree(b)
	var sb := b.get_theme_stylebox("normal")
	assert_true(sb is StyleBoxTexture, "금빛 버튼은 그림")
	var st: Dictionary = DataDB.layout["button_skin"]
	var tex: Texture2D = (sb as StyleBoxTexture).texture
	assert_eq((sb as StyleBoxTexture).texture_margin_left, roundf(tex.get_width() * float(st["margin_x_frac"])))
	assert_eq((sb as StyleBoxTexture).texture_margin_left, (sb as StyleBoxTexture).texture_margin_right)
	var pressed: StyleBoxTexture = b.get_theme_stylebox("pressed")
	assert_lt(pressed.modulate_color.r, 1.0, "누르면 어두워짐")
	assert_true(b.get_combined_minimum_size().x <= b.size.x, "그림 여백 때문에 버튼이 커지지 않음")


func test_other_buttons_stay_flat() -> void:
	var b := Hud.make_button("마당 고르기", Color("#d9c9ad"))
	add_child_autofree(b)
	assert_true(b.get_theme_stylebox("normal") is StyleBoxFlat)


func test_button_texture_left_right_symmetric() -> void:
	var img: Image = load(DataDB.layout["button_skin"]["texture"]).get_image()
	if img.is_compressed():
		img.decompress()
	var w := img.get_width()
	var worst := 0.0
	for y in range(0, img.get_height(), 5):
		for x in range(0, w / 2, 5):
			worst = maxf(worst, _diff(img.get_pixel(x, y), img.get_pixel(w - 1 - x, y)))
	assert_lt(worst, 0.12, "좌우 대칭(양 끝 구름이 같아야 늘려도 어색하지 않음)")
