extends GutTest
## 첫 화면: 임시 문구("그레이박스") 없이 제목·문구·시작 버튼, 수호물(왼쪽, 오른쪽 봄)·잡귀(오른쪽)가 모두 화면 안에 서 있고,
## 등장 연출이 끝나면 버튼이 보이고 눌린다. 글자는 화면을 넘치지 않는다.

var menu: Control


func before_each() -> void:
	menu = load("res://scenes/main_menu.tscn").instantiate()
	add_child_autofree(menu)
	await wait_seconds(1.3)   # 등장 연출이 끝날 때까지


func test_no_placeholder_text() -> void:
	for l in menu.find_children("*", "Label", true, false):
		assert_false(l.text.contains("그레이박스"), "임시 문구 없음")
	if ResourceLoader.exists(menu.LOGO_PATH):
		assert_true(menu.title is TextureRect, "로고 그림이 있으면 그림으로")
	else:
		assert_eq(menu.title.text, "액막이")


func test_characters_inside_screen() -> void:
	var cfg: Dictionary = DataDB.layout["main_menu"]
	assert_eq(menu.units.size(), cfg["guardians"].size() + cfg["spirits"].size() + cfg["guardians_back"].size() + cfg["spirits_back"].size()
		+ cfg["guardians_far"].size() + cfg["spirits_far"].size())
	var vp := menu.get_viewport_rect().size
	for u in menu.units:
		var half: float = u.box_px * u.scale.x * 0.5
		assert_gte(u.position.x - half, 0.0, "%s 왼쪽이 화면 안" % u.name)
		assert_lte(u.position.x + half, vp.x, "%s 오른쪽이 화면 안" % u.name)
		assert_lte(u.position.y, vp.y, "%s 발이 화면 안" % u.name)
		assert_almost_eq(u.modulate.a, 1.0, 0.01, "등장 끝나면 다 보임")


func test_start_button_visible_and_texts_fit() -> void:
	assert_almost_eq(menu.start_button.modulate.a, 1.0, 0.01, "등장 끝나면 버튼 보임")
	var vp := menu.get_viewport_rect().size
	for l in menu.find_children("*", "Label", true, false):
		if l.is_visible_in_tree() and l.text != "":
			assert_lte(l.get_minimum_size().x, maxf(l.size.x, vp.x), "%s 글자가 화면 폭 안" % l.text)


## 배경은 비율 그대로, 왼쪽이 비지 않고, 오른쪽 끝 워터마크(✦) 자리는 화면 밖(2026-11-08 긴 폰에서 보였음).
func test_background_hides_watermark() -> void:
	var vp := menu.get_viewport_rect().size
	var usable := float(DataDB.layout["scene"]["bg_usable_width_frac"])
	var bg: TextureRect = menu.bg
	assert_lte(bg.position.x, 0.0, "왼쪽이 비지 않음")
	assert_gte(bg.position.x + bg.size.x * usable, vp.x - 0.5, "워터마크 자리는 화면 밖")
	assert_gte(bg.size.y, vp.y - 0.5, "아래가 비지 않음")
	var t: Texture2D = bg.texture
	assert_almost_eq(bg.size.x / bg.size.y, t.get_width() / float(t.get_height()), 0.001, "찌그러지지 않음")


## 시작 버튼이 캐릭터를 가리지 않는다(2026-11-08 도깨비 방망이와 겹쳤음).
func test_start_button_clear_of_characters() -> void:
	var b: Rect2 = menu.start_button.get_global_rect()
	for u in menu.units:
		var h: float = u.box_px * u.scale.y
		var w: float = h * 0.9
		var r := Rect2(u.position.x - w * 0.5, u.position.y - h, w, h)
		assert_false(b.intersects(r), "버튼이 %s와 겹침" % u.name)


## 제목·문구·버튼이 서로 겹치지 않는다(2026-11-08 버튼을 올렸더니 문구와 붙었음).
func test_title_tagline_button_do_not_overlap() -> void:
	var rects := []
	if menu.title is TextureRect:
		rects.append(Rect2(menu.title.position, menu.title.size))
	for l in menu.find_children("*", "Label", true, false):
		if l.get_parent() == menu and l.text != "":
			var sz: Vector2 = l.get_minimum_size()
			rects.append(Rect2(l.position + Vector2((l.size.x - sz.x) * 0.5, 0), sz))
	rects.append(menu.start_button.get_global_rect())
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "%d번과 %d번이 겹침" % [i, j])


## 로고는 화면 폭 안, 비율 그대로(찌그러지지 않음).
func test_logo_fits_and_keeps_aspect() -> void:
	if not menu.title is TextureRect:
		pass_test("로고 그림 없음 — 글자 제목")
		return
	var t: TextureRect = menu.title
	var vp := menu.get_viewport_rect().size
	assert_gte(t.position.x, 0.0)
	assert_lte(t.position.x + t.size.x, vp.x)
	assert_almost_eq(t.size.x / t.size.y, t.texture.get_width() / float(t.texture.get_height()), 0.01)


## 첫 화면 뒷줄: 마당 2 캐릭터가 앞줄 뒤(먼저 그려짐), 조금 위에 서고, 모든 수호물·잡귀(작은 그림자 빼고)가 첫 화면에 나온다.
## (2026-11-21 사용자: "첫 화면에 마당 2 캐릭터도 넣어줘"; 2026-11-26 마당 3은 맨 뒷줄)
func test_back_row_shows_yard_two_behind_front_row() -> void:
	var cfg: Dictionary = DataDB.layout["main_menu"]
	var ids := []
	for u in menu.units:
		ids.append(u.unit_id)
	for id in DataDB.guardians:
		assert_has(ids, id, "첫 화면에 수호물 %s" % id)
	for id in DataDB.spirits:
		if id != "shadow_small":
			assert_has(ids, id, "첫 화면에 잡귀 %s" % id)
	var front_y := -INF
	var back_y := INF
	for u in menu.units:
		var back: bool = cfg["guardians_back"].has(u.unit_id) or cfg["spirits_back"].has(u.unit_id) \
			or cfg["guardians_far"].has(u.unit_id) or cfg["spirits_far"].has(u.unit_id)   # 맨 뒷줄(마당 3)도 뒷줄
		if back:
			back_y = minf(back_y, u.position.y)
		else:
			front_y = maxf(front_y, u.position.y)
	assert_lt(back_y, front_y, "뒷줄이 앞줄보다 위에 섬")
	# 뒷줄은 앞줄보다 먼저 붙어 뒤에 그려짐
	var first_front := 999
	var last_back := -1
	for u in menu.units:
		var back: bool = cfg["guardians_back"].has(u.unit_id) or cfg["spirits_back"].has(u.unit_id) \
			or cfg["guardians_far"].has(u.unit_id) or cfg["spirits_far"].has(u.unit_id)   # 맨 뒷줄(마당 3)도 뒷줄
		if back:
			last_back = maxi(last_back, u.get_index())
		else:
			first_front = mini(first_front, u.get_index())
	assert_lt(last_back, first_front, "뒷줄이 앞줄 뒤에 그려짐")
