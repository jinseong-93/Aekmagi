class_name ResumePanel
extends ColorRect
## 첫 화면의 "하던 판이 있어요" 창: 판 도중에 앱이 꺼졌거나 튕겼으면 다시 켤 때 그 판을 처음부터 다시 할지 묻는다.
## (2026-11-24 사용자: "다시 게임 접속 시 몇라운드 진행 중 종료나 팅겼는데 이어하겠냐고 물어보는 식으로 할까 ?" → "진행하자")
## 판 도중 상태(잡귀 위치·부적)는 남기지 않는다 — 그 판을 같은 카드로 처음부터. 글은 layout.json resume.

signal answered(yes: bool)

const PAPER := Color("#f1e2bf")
const INK := Color("#3a2418")
const PANEL_W := 980.0
const TEXT_PX := 32

var panel: Panel
var text_label: Label
var yes_button: Button
var no_button: Button
var stage_num := 0
var stage_name := ""


## n: 판 번호, display_name: 스테이지 이름("20. 이무기" — 앞 번호는 떼고 씀)
func setup(n: int, display_name: String) -> ResumePanel:
	stage_num = n
	var parts := display_name.split(". ", true, 1)
	stage_name = parts[1] if parts.size() == 2 and parts[0].is_valid_int() else display_name
	return self


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	var vp := get_viewport_rect().size
	color = Color(0, 0, 0, 0.55)
	size = vp
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cfg: Dictionary = DataDB.layout["resume"]
	var pad := UiStyle.panel_pad()

	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", UiStyle.paper_panel(PAPER))
	add_child(panel)
	var title := UiStyle.label(cfg["title"], 52, INK, 0)
	title.size = Vector2(PANEL_W, 80)
	title.position = Vector2(0, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)

	var msg := str(cfg["text"]).format({"n": stage_num, "name": stage_name})
	var wrapped := UiStyle.wrap_words(msg, UiStyle.FONT_REGULAR, TEXT_PX, PANEL_W - pad * 2.0)
	text_label = UiStyle.label(wrapped, TEXT_PX, INK, 0)
	text_label.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.size = Vector2(PANEL_W - pad * 2.0, text_label.get_minimum_size().y)
	text_label.position = Vector2(pad, 130)
	panel.add_child(text_label)

	var by := text_label.position.y + text_label.size.y + 40.0
	yes_button = Hud.make_button(cfg["yes"], UiStyle.GOLD)
	no_button = Hud.make_button(cfg["no"], Color("#d9c9ad"))
	var gap := 40.0
	var x0 := (PANEL_W - yes_button.size.x - no_button.size.x - gap) * 0.5
	no_button.position = Vector2(x0, by)
	yes_button.position = Vector2(x0 + no_button.size.x + gap, by)
	yes_button.pressed.connect(_answer.bind(true))
	no_button.pressed.connect(_answer.bind(false))
	panel.add_child(no_button)
	panel.add_child(yes_button)
	panel.size = Vector2(PANEL_W, by + yes_button.size.y + 44.0)
	panel.position = (vp - panel.size) * 0.5


func _answer(yes: bool) -> void:
	Audio.play_sfx("ui_tap")
	answered.emit(yes)
	queue_free()
