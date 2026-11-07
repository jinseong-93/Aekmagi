class_name UnitView
extends Node2D
## 수호물·잡귀 한 명의 그림. 원점 = 발끝 가운데.
## res://assets/chars/<id>.png가 있으면 그 그림을, 없으면 같은 크기의 색 네모 + 이름을 그린다.
## 판정 로직 없음: 시그널로 받은 일을 보여 주기만 한다.

const CHAR_DIR := "res://assets/chars"
const HIT_FLASH := Color(1.9, 1.9, 1.9)

var box_px: float
var is_spirit: bool
var _body: Node2D
var _hp_back: ColorRect
var _hp_fill: ColorRect
var _flash_tween: Tween
var _tint := Color.WHITE   # 평소 색(감속되면 푸르게). 번쩍인 뒤 이 색으로 돌아온다.


func setup(id: String, display_name: String, color: Color, size_px: float, spirit: bool) -> void:
	box_px = size_px
	is_spirit = spirit
	_body = Node2D.new()
	add_child(_body)
	var tex_path := CHAR_DIR.path_join(id + ".png")
	if ResourceLoader.exists(tex_path):
		var spr := Sprite2D.new()
		spr.texture = load(tex_path)
		spr.centered = false
		var s := box_px / float(spr.texture.get_height())
		spr.scale = Vector2(s, s)
		spr.position = Vector2(-spr.texture.get_width() * s * 0.5, -box_px)
		_body.add_child(spr)
	else:
		_body.add_child(_make_placeholder(display_name, color))
	_make_hp_bar()


func _make_placeholder(display_name: String, color: Color) -> Control:
	var panel := Panel.new()
	panel.size = Vector2(box_px, box_px)
	panel.position = Vector2(-box_px * 0.5, -box_px)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = color if not is_spirit else Color(color, 0.82)
	sb.border_color = color.darkened(0.55)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(18 if not is_spirit else 48)
	panel.add_theme_stylebox_override("panel", sb)
	var label := Label.new()
	label.text = display_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = panel.size
	label.add_theme_font_override("font", UiStyle.FONT)
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", color.darkened(0.7))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(label)
	return panel


func _make_hp_bar() -> void:
	var w := box_px * 0.7
	_hp_back = ColorRect.new()
	_hp_back.color = Color(0, 0, 0, 0.55)
	_hp_back.size = Vector2(w, 10)
	_hp_back.position = Vector2(-w * 0.5, -box_px - 18)
	_hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color("#7fd26b") if not is_spirit else Color("#e05a5a")
	_hp_fill.size = Vector2(w - 4, 6)
	_hp_fill.position = Vector2(2, 2)
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_back.add_child(_hp_fill)
	_hp_back.visible = false
	add_child(_hp_back)


func show_hp(ratio: float) -> void:
	_hp_back.visible = ratio < 1.0
	_hp_fill.size.x = (_hp_back.size.x - 4) * clampf(ratio, 0.0, 1.0)


## 일반 사건: 피격 번쩍 한 번(짧게).
func flash() -> void:
	if _flash_tween and _flash_tween.is_running():
		return
	_body.modulate = HIT_FLASH
	_flash_tween = create_tween()
	_flash_tween.tween_property(_body, "modulate", _tint, 0.1)


## 상태 색(감속 등). 같은 색이면 아무것도 안 함.
func set_tint(c: Color) -> void:
	if c == _tint:
		return
	_tint = c
	if not (_flash_tween and _flash_tween.is_running()):
		_body.modulate = _tint


## 공격: 살짝 뒤로 젖혔다가 앞으로 기울기.
func attack() -> void:
	var t := create_tween()
	t.tween_property(_body, "rotation", -0.03, 0.08)
	t.tween_property(_body, "rotation", 0.045, 0.06)
	t.tween_property(_body, "rotation", 0.0, 0.14)


## 배치: 위에서 툭 떨어지며 찌그러졌다 복원.
func pop_in() -> void:
	_body.scale = Vector2(1.15, 0.8)
	_body.position.y = -24
	var t := create_tween().set_parallel()
	t.tween_property(_body, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_body, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN)


## 퇴장: 줄어들며 흐려진 뒤 스스로 지운다.
func vanish() -> void:
	_hp_back.visible = false
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_property(_body, "scale", Vector2(0.6, 1.25) if is_spirit else Vector2(1.2, 0.5), 0.25)
	t.chain().tween_callback(queue_free)
