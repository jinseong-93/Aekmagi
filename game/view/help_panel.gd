class_name HelpPanel
extends ColorRect
## 도움말 창: 조작법을 한곳에(놓기·부적·액막이·거두기·살펴보기·빨리 감기·지는 때·별 셋). 멈춤 메뉴와 첫 화면에서 연다.
## (2026-11-13 사용자: "게임이 불친철하다는 평" → "안 알려 주는 조작이 여럿 있습니다" — 거두기·빨리 감기·눌러서 살펴보기·별 조건은
##  어디에도 설명이 없었음.) 글은 layout.json help, 별 조건은 balance.json stars에서 가져온다.
## 설정 창과 같은 방식: 멈춘 동안에도 눌리고(PROCESS_MODE_ALWAYS), 화면을 덮고, 다른 UI보다 위.

signal closed

const PAPER := Color("#f1e2bf")
const INK := Color("#3a2418")
const SEAL := Color("#b8322a")
const PANEL_W := 1120.0
const LABEL_W := 190.0
const LABEL_PX := 30
const TEXT_PX := 26
const ROW_GAP := 14.0

var panel: Panel
var rows: Array = []   # [[이름 Label, 설명 Label], …] (테스트용)
var close_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	var vp := get_viewport_rect().size
	color = Color(0, 0, 0, 0.55)
	size = vp
	mouse_filter = Control.MOUSE_FILTER_STOP
	var cfg: Dictionary = DataDB.layout["help"]
	var entries: Array = cfg["rows"].duplicate()
	var star_texts: PackedStringArray = []
	for c in DataDB.balance["stars"]:
		star_texts.append(c["text"])
	entries.append({"label": cfg["stars_label"], "text": " · ".join(star_texts)})

	var pad := UiStyle.panel_pad()
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", UiStyle.paper_panel(PAPER))
	add_child(panel)
	var title := UiStyle.label(cfg["title"], 52, INK, 0)
	title.size = Vector2(PANEL_W, 80)
	title.position = Vector2(0, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var text_w := PANEL_W - pad * 2.0 - LABEL_W
	var y := 124.0
	for e in entries:
		var name := UiStyle.label(e["label"], LABEL_PX, SEAL, 0)
		name.position = Vector2(pad, y)
		panel.add_child(name)
		var wrapped := UiStyle.wrap_words(e["text"], UiStyle.FONT_REGULAR, TEXT_PX, text_w)
		var text := UiStyle.label(wrapped, TEXT_PX, INK, 0)
		text.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		text.position = Vector2(pad + LABEL_W, y + 3.0)
		panel.add_child(text)
		rows.append([name, text])
		var h := UiStyle.FONT_REGULAR.get_multiline_string_size(wrapped, HORIZONTAL_ALIGNMENT_LEFT, -1, TEXT_PX).y
		y += maxf(h, 40.0) + ROW_GAP
	close_button = Hud.make_button(Lang.t("닫기"), Color("#d9c9ad"))
	close_button.position = Vector2((PANEL_W - close_button.size.x) * 0.5, y + 10.0)
	close_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		closed.emit()
		queue_free())
	panel.add_child(close_button)
	panel.size = Vector2(PANEL_W, close_button.position.y + close_button.size.y + 34.0)
	panel.position = (vp - panel.size) * 0.5
