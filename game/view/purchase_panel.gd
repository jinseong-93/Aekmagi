class_name PurchasePanel
extends ColorRect
## "전체 열기" 창(2026-12-08 사용자: "이 방식으로 확정하고 1번부터 진행해줘"): 체험판에서 잠긴 마당을 누르거나
## 마지막 무료 판을 이겼을 때 연다. 무엇이 열리는지(글 + 새 수호물 그림) · 가격 버튼 · 구매 복원 · 닫기.
## 실제 결제는 Store가 공급자에 맡긴다. 처리 중엔 버튼을 막고, 결과를 한 줄로 보여 준다.
## 글은 layout.json store. 화면 전체를 덮고 멈춘 동안에도 눌린다(설정·도움말 창과 같은 방식).

signal purchased   # 구매·복원으로 전체판이 됨(창은 스스로 닫힘)
signal closed

const PAPER := Color("#f1e2bf")
const INK := Color("#3a2418")
const SEAL := Color("#b8322a")
const PANEL_W := 1040.0
const ICON_PX := 96.0

var panel: Panel
var buy_button: Button
var restore_button: Button
var close_button: Button
var status: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 210
	var vp := get_viewport_rect().size
	color = Color(0, 0, 0, 0.6)
	size = vp
	mouse_filter = Control.MOUSE_FILTER_STOP
	var c: Dictionary = DataDB.layout["store"]
	var pad := UiStyle.panel_pad()
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", UiStyle.paper_panel(PAPER))
	add_child(panel)
	var title := UiStyle.label(c["title"], 56, INK, 0)
	title.size = Vector2(PANEL_W, 84)
	title.position = Vector2(0, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var y := 124.0
	for line in c["lines"]:
		var l := UiStyle.label(UiStyle.wrap_words(line, UiStyle.FONT_REGULAR, 28, PANEL_W - pad * 2.0), 28, INK, 0)
		l.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		l.size = Vector2(PANEL_W, l.get_minimum_size().y)
		l.position = Vector2(0, y)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(l)
		y += l.size.y + 6.0
	# 열리는 수호물 그림(이름과 함께)
	y += 14.0
	var ids: Array = c["show_guardians"]
	var gap := 150.0
	var x0 := (PANEL_W - ids.size() * gap) * 0.5
	for i in ids.size():
		var id: String = ids[i]
		if not DataDB.guardians.has(id):
			continue
		var icon := UiStyle.char_icon(id, ICON_PX)
		icon.position = Vector2(x0 + i * gap + (gap - ICON_PX) * 0.5, y)
		panel.add_child(icon)
		var nm := UiStyle.label(DataDB.guardians[id]["name"], 22, INK, 0)
		nm.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		nm.size = Vector2(gap, 30)
		nm.position = Vector2(x0 + i * gap, y + ICON_PX + 4.0)
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(nm)
	y += ICON_PX + 50.0
	status = UiStyle.label("", 26, SEAL, 0)
	status.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	status.size = Vector2(PANEL_W, 36)
	status.position = Vector2(0, y)
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(status)
	y += 50.0
	buy_button = Hud.make_button(str(c["buy"]) % Store.price_text(), UiStyle.GOLD)
	buy_button.size.x = maxf(buy_button.size.x, 440.0)
	buy_button.position = Vector2((PANEL_W - buy_button.size.x) * 0.5, y)
	buy_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		_set_busy(true)
		Store.purchase())
	panel.add_child(buy_button)
	y += buy_button.size.y + 20.0
	restore_button = Hud.make_button(c["restore"], Color("#d9c9ad"))
	close_button = Hud.make_button(c["close"], Color("#d9c9ad"))
	var w := restore_button.size.x + 30.0 + close_button.size.x
	restore_button.position = Vector2((PANEL_W - w) * 0.5, y)
	close_button.position = Vector2(restore_button.position.x + restore_button.size.x + 30.0, y)
	restore_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		_set_busy(true)
		Store.restore())
	close_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		_close())
	panel.add_child(restore_button)
	panel.add_child(close_button)
	panel.size = Vector2(PANEL_W, y + restore_button.size.y + 40.0)
	panel.position = (vp - panel.size) * 0.5
	Store.changed.connect(_on_changed)
	Store.failed.connect(_on_failed)
	_set_busy(Store.busy)


func _set_busy(on: bool) -> void:
	buy_button.disabled = on
	restore_button.disabled = on
	if on:
		status.text = DataDB.layout["store"]["busy"]


func _on_changed() -> void:
	status.text = DataDB.layout["store"]["done"]
	purchased.emit()
	_close()


func _on_failed(reason: String) -> void:
	_set_busy(false)
	status.text = str(DataDB.layout["store"]["fail"].get(reason, reason))


func _close() -> void:
	if Store.changed.is_connected(_on_changed):
		Store.changed.disconnect(_on_changed)
		Store.failed.disconnect(_on_failed)
	closed.emit()
	queue_free()
