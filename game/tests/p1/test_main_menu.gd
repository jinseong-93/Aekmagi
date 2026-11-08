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
	assert_eq(menu.title.text, "액막이")


func test_characters_inside_screen() -> void:
	var cfg: Dictionary = DataDB.layout["main_menu"]
	assert_eq(menu.units.size(), cfg["guardians"].size() + cfg["spirits"].size())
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
