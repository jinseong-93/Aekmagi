extends GutTest
## QA: title_font_covers_text — 큰 글자용 붓 명조(송명)는 게임에서 쓰는 한글을 모두 가지고 있다(없으면 그 글자만 고딕으로 섞여 보임).
## 큰 글자(layout title_font_min_px 이상)는 송명, 작은 글자는 고딕.

func test_title_font_has_every_korean_char_used() -> void:
	var text := ""
	for dir in ["res://data", "res://data/stages", "res://scenes", "res://view", "res://autoload"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".json") or f.ends_with(".gd"):
				text += FileAccess.get_file_as_string(dir + "/" + f)
	var missing := ""
	var seen := {}
	var font: Font = UiStyle.TITLE_FILE
	for i in text.length():
		var c := text.unicode_at(i)
		if c >= 0xAC00 and c <= 0xD7A3 and not seen.has(c):
			seen[c] = true
			if not font.has_char(c):
				missing += String.chr(c)
	assert_eq(missing, "", "송명에 없는 글자: " + missing)


func test_big_labels_use_title_font() -> void:
	var mn := int(DataDB.layout["title_font_min_px"])
	var big := UiStyle.label("마당을 지켜냈다!", mn)
	var small := UiStyle.label("물리친 잡귀", mn - 1)
	assert_eq(big.get_theme_font("font"), UiStyle.FONT_TITLE)
	assert_eq(small.get_theme_font("font"), UiStyle.FONT)
	big.free()
	small.free()
