extends Control
## 마당(스테이지) 고르기. 앞 스테이지를 깨야 다음이 열린다. 칸마다 등장 잡귀·새 수호물을 보여 준다.

const COLS := 5
const SLOT := Vector2(300, 250)
const GAP := 36.0


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color("#2b1d17")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var title := UiStyle.label("마당 고르기", 64, UiStyle.TEXT, 8)
	title.position = Vector2(80, 60)
	add_child(title)
	var back := Hud.make_button("처음으로", Color("#bfb3a6"))
	back.position = Vector2(size.x - back.size.x - 80, 60)
	back.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	add_child(back)

	var total_w := COLS * SLOT.x + (COLS - 1) * GAP
	var x0 := (size.x - total_w) * 0.5
	for i in DataDB.stage_order.size():
		var id: String = DataDB.stage_order[i]
		var slot := _make_slot(id)
		slot.position = Vector2(x0 + (i % COLS) * (SLOT.x + GAP), 230 + (i / COLS) * (SLOT.y + GAP))
		add_child(slot)


func _make_slot(stage_id: String) -> Control:
	var stage := DataDB.get_stage(stage_id)
	var open := SaveManager.is_unlocked(stage_id, DataDB.stage_order)
	var cleared := SaveManager.is_cleared(stage_id)
	var b := Button.new()
	b.size = SLOT
	b.disabled = not open
	var color := Color("#4a3427") if open else Color("#2f2520")
	var border := UiStyle.GOLD if cleared else (Color(1, 1, 1, 0.25) if open else Color(1, 1, 1, 0.08))
	b.add_theme_stylebox_override("normal", UiStyle.box(color, border, 4, 20))
	b.add_theme_stylebox_override("hover", UiStyle.box(color.lightened(0.08), border, 4, 20))
	b.add_theme_stylebox_override("pressed", UiStyle.box(color.darkened(0.15), border, 4, 20))
	b.add_theme_stylebox_override("disabled", UiStyle.box(color, border, 4, 20))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		_start(stage_id))

	var name := UiStyle.label(stage.get("name", stage_id), 32, UiStyle.TEXT if open else UiStyle.TEXT_DIM, 0)
	name.position = Vector2(24, 20)
	name.size = Vector2(SLOT.x - 48, 50)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_child(name)

	var spirits: Array = []
	for ev in stage.get("spawns", []):
		var n: String = DataDB.spirits[ev["spirit"]]["name"]
		if not spirits.has(n):
			spirits.append(n)
	var info := UiStyle.label("잡귀: " + ", ".join(spirits) if open else "앞 마당을 지키면 열린다", 24, UiStyle.TEXT_DIM, 0)
	info.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	info.position = Vector2(24, 86)
	info.size = Vector2(SLOT.x - 48, 70)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.add_child(info)

	var number := DataLoader.stage_number(stage_id)
	var new_cards: Array = []
	for id in stage.get("cards", []):
		if int(DataDB.guardians[id]["unlock_stage"]) == number and number > 1:
			new_cards.append(DataDB.guardians[id]["name"])
	if open and not new_cards.is_empty():
		var nc := UiStyle.label("새 수호물: " + ", ".join(new_cards), 24, UiStyle.GOLD, 0)
		nc.position = Vector2(24, SLOT.y - 56)
		nc.size = Vector2(SLOT.x - 120, 36)
		b.add_child(nc)
	if cleared:
		var mark := UiStyle.label("지킴", 26, UiStyle.GOLD, 4)
		mark.position = Vector2(SLOT.x - 84, SLOT.y - 56)
		b.add_child(mark)
	return b


func _start(stage_id: String) -> void:
	GameState.start_stage(stage_id, PackedStringArray(DataDB.get_stage(stage_id)["cards"]))
	get_tree().change_scene_to_file("res://scenes/battle.tscn")
