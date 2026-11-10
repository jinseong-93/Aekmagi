class_name CardView
extends Control
## 수호물 카드 한 장. 탭하면 pressed. 상태(대기·부족·선택)는 바깥이 refresh()로 알려 준다.

signal pressed(card_id: String)
signal long_pressed(card_id: String)   # 길게 누름: 설명 보이기
signal released(card_id: String)       # 손을 뗌: 설명 숨기기

var longpress_sec := 0.45   # HUD가 layout.json 값으로 바꿔 줌
var _press_id := 0

var card_id: String
var _bg: Panel
var _cool: ColorRect
var _name: Label
var _cost: Label
var _selected := false
var _usable := true
var _base_y := 0.0
var _skin: StyleBoxTexture   # 나무 카드 틀 그림(layout.card_skin). 없으면 null → 단색 상자
var _fill: Panel             # 틀 안 진한 바탕(캐릭터가 갈색 판에 묻히지 않게, dark_center)
var _sel: Panel              # 고른 카드의 금빛 테두리(틀 그림 위에)
var _alert: Panel   # 붉은 테두리(액막이 버튼: 뚫릴 듯한 줄이 있을 때). 필요할 때 만듦

const SELECT_LIFT_PX := 10.0


func setup(id: String, def: Dictionary, color: Color, card_size: Vector2) -> void:
	card_id = id
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP

	_make_bg(card_size)

	var art_rect := Rect2(Vector2(10, 6), Vector2(card_size.x - 20, card_size.y - 56))
	var tex_path := UnitView.CHAR_DIR.path_join(id + ".png")
	if ResourceLoader.exists(tex_path):
		# 그림이 있으면 카드에도 그 그림(파일 교체만으로 바뀜). 이름은 그림을 가리지 않게 숨긴다.
		var art := TextureRect.new()
		art.texture = load(tex_path)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.position = art_rect.position
		art.size = art_rect.size
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
	else:
		var swatch := Panel.new()
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		swatch.add_theme_stylebox_override("panel", UiStyle.box(color, color.darkened(0.5), 3, 10))
		swatch.size = Vector2(card_size.x - 36, card_size.x - 52)
		swatch.position = Vector2(18, 14)
		add_child(swatch)
		_name = UiStyle.label(def["name"], 24, UiStyle.TEXT, 6)
		_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_name.size = Vector2(card_size.x, swatch.size.y)
		_name.position = Vector2(0, swatch.position.y)
		add_child(_name)

	_cost = UiStyle.label(str(int(def["cost"])), 30, UiStyle.GOLD, 6)
	_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cost.size = Vector2(card_size.x, 40)
	_cost.position = Vector2(0, card_size.y - 46)
	add_child(_cost)

	_cool = ColorRect.new()
	_cool.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cool.color = Color(0, 0, 0, 0.55)
	_cool.size = Vector2(card_size.x, 0)
	add_child(_cool)
	_apply_style()


## 비용·대기가 없는 도구 카드(거두기). 글자만 크게.
func setup_tool(id: String, text: String, card_size: Vector2, icon: Control = null) -> void:
	card_id = id
	custom_minimum_size = card_size
	size = card_size
	pivot_offset = card_size * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	_make_bg(card_size)
	_name = UiStyle.label(text, 30 if icon == null else 26, UiStyle.TEXT, 6)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_name.size = card_size if icon == null else Vector2(card_size.x, 44)
	if icon:
		# 그림은 위, 글자는 아래(액막이 버튼)
		icon.position = Vector2((card_size.x - icon.size.x) * 0.5, 12)
		add_child(icon)
		_name.position.y = card_size.y - 52
	add_child(_name)
	# refresh()가 쓰는 비용·대기 표시는 도구 카드에선 숨긴 채로 둔다(트리에 붙여야 메모리가 안 샘).
	_cost = UiStyle.label("", 1)
	_cost.visible = false
	add_child(_cost)
	_cool = ColorRect.new()
	_cool.visible = false
	add_child(_cool)
	_apply_style()


## 카드 바탕: 틀 그림(있으면) + 틀 안 진한 바탕 + 고름 테두리. 2026-11-10 사용자: "B 하나씩 진행하자" ② 카드 틀
func _make_bg(card_size: Vector2) -> void:
	_bg = Panel.new()
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.size = card_size
	add_child(_bg)
	_skin = UiStyle.skin_box("card_skin")
	if _skin == null:
		return
	var skin: Dictionary = DataDB.layout["card_skin"]
	if skin["dark_center"]:
		var inner := roundf(float(mini(_skin.texture.get_width(), _skin.texture.get_height())) * float(skin["inner_frac"]))
		_fill = Panel.new()
		_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fill.position = Vector2(inner, inner)
		_fill.size = card_size - Vector2(inner, inner) * 2.0
		add_child(_fill)
	_sel = Panel.new()
	_sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sel.add_theme_stylebox_override("panel", UiStyle.box(Color.TRANSPARENT, UiStyle.GOLD, 6, 14))
	_sel.size = card_size
	_sel.visible = false


func set_tool_text(text: String) -> void:
	if _name.text != text:
		_name.text = text


func refresh(cooldown_ratio: float, affordable: bool, selected: bool) -> void:
	_cool.size.y = size.y * clampf(cooldown_ratio, 0.0, 1.0)
	var usable := affordable and cooldown_ratio <= 0.0
	_cost.add_theme_color_override("font_color", UiStyle.GOLD if affordable else UiStyle.DANGER)
	if usable != _usable or selected != _selected:
		_usable = usable
		_selected = selected
		_apply_style()


func _apply_style() -> void:
	var fill := Color("#3a2a20") if _usable else Color("#2a221d")
	if _skin:
		_bg.add_theme_stylebox_override("panel", _skin)
		if _fill:
			_fill.add_theme_stylebox_override("panel", UiStyle.box(fill, Color(0, 0, 0, 0.5), 2, 4))
		if _sel.get_parent() == null:
			add_child(_sel)   # 맨 위(그림·비용 위)에 오도록 마지막에 붙임
		_sel.visible = _selected
	else:
		var border := UiStyle.GOLD if _selected else Color(1, 1, 1, 0.18)
		_bg.add_theme_stylebox_override("panel", UiStyle.box(fill, border, 6 if _selected else 3, 14))
	modulate = Color.WHITE if _usable or _selected else Color(0.72, 0.72, 0.72)
	position.y = _base_y - (SELECT_LIFT_PX if _selected else 0.0)


## 붉은 테두리 세기 0~1(0이면 숨김). 맥박은 부르는 쪽이 값으로 넣어 준다.
func set_alert(a: float) -> void:
	if a <= 0.0:
		if _alert:
			_alert.visible = false
		return
	if _alert == null:
		_alert = Panel.new()
		_alert.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_alert.add_theme_stylebox_override("panel", UiStyle.box(Color.TRANSPARENT, UiStyle.DANGER, 5, 18))
		_alert.position = Vector2(-6, -6)
		_alert.size = size + Vector2(12, 12)
		add_child(_alert)
	_alert.visible = true
	_alert.modulate.a = clampf(a, 0.0, 1.0)


func alert_level() -> float:
	return _alert.modulate.a if _alert and _alert.visible else 0.0


## 카드가 놓일 기본 y. 선택되면 그보다 조금 위로 올라온다.
func set_base_y(y: float) -> void:
	_base_y = y
	_apply_style()


func _gui_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT):
		return
	accept_event()
	if event.pressed:
		var t := create_tween()
		scale = Vector2(0.92, 0.92)
		t.tween_property(self, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pressed.emit(card_id)   # 누르자마자 선택(빠른 반응)
		_press_id += 1
		var my_id := _press_id
		await get_tree().create_timer(longpress_sec).timeout
		if my_id == _press_id and is_inside_tree():   # 그동안 손을 떼지 않았으면 길게 누름
			long_pressed.emit(card_id)
	else:
		_press_id += 1
		released.emit(card_id)
