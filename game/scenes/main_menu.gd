extends Control
## 첫 화면(임시). 메뉴·스테이지 선택은 M4에서. 지금은 1스테이지 시작만.

const FIRST_STAGE := "stage_01"


func _ready() -> void:
	var title := UiStyle.label("액막이", 120, UiStyle.TEXT, 14)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size = Vector2(900, 170)
	title.position = Vector2((size.x - title.size.x) * 0.5, 250)
	add_child(title)
	var sub := UiStyle.label("(가칭) 그레이박스", 32, UiStyle.TEXT_DIM, 0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.size = Vector2(900, 50)
	sub.position = Vector2((size.x - sub.size.x) * 0.5, 420)
	add_child(sub)

	var stage: Dictionary = DataDB.get_stage(FIRST_STAGE)
	var b := Button.new()
	b.text = stage.get("name", FIRST_STAGE)
	b.size = Vector2(520, 120)
	b.position = Vector2((size.x - b.size.x) * 0.5, 600)
	b.add_theme_font_override("font", UiStyle.FONT)
	b.add_theme_font_size_override("font_size", 44)
	for state in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(state, Color("#2b1d17"))
	b.add_theme_stylebox_override("normal", UiStyle.box(UiStyle.GOLD, UiStyle.GOLD.darkened(0.4), 5, 22))
	b.add_theme_stylebox_override("hover", UiStyle.box(UiStyle.GOLD.lightened(0.1), UiStyle.GOLD.darkened(0.4), 5, 22))
	b.add_theme_stylebox_override("pressed", UiStyle.box(UiStyle.GOLD.darkened(0.15), UiStyle.GOLD.darkened(0.5), 5, 22))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(_start)
	add_child(b)


func _start() -> void:
	GameState.start_stage(FIRST_STAGE, PackedStringArray(DataDB.get_stage(FIRST_STAGE)["cards"]))
	get_tree().change_scene_to_file("res://scenes/battle.tscn")
