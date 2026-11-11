class_name SettingsPanel
extends ColorRect
## 설정 창: 배경음·효과음·진동 켜기/끄기(저장됨). 첫 화면과 잠깐 멈춤 메뉴에서 연다.
## 게임이 멈춘 동안에도 눌리게 PROCESS_MODE_ALWAYS. 화면 전체를 어둡게 덮고 다른 UI보다 위(z_index).
## (2026-11-08 사용자: "1번 설정부터 진행해줘" — 소리를 끌 방법이 없었음)

signal closed

const ROWS := [["music", "배경음"], ["sfx", "효과음"], ["haptics", "진동"]]
const PC_ROWS := [["fullscreen", "전체 화면"]]   # 창 모드를 바꿀 수 있는 기기(PC)에서만 보임
const PAPER := Color("#f1e2bf")
const INK := Color("#3a2418")

var toggles := {}   # key → Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 200
	var vp := get_viewport_rect().size
	color = Color(0, 0, 0, 0.55)
	size = vp
	mouse_filter = Control.MOUSE_FILTER_STOP
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiStyle.paper_panel(PAPER))
	var rows: Array = ROWS + (PC_ROWS if WindowMode.supported() else [])
	panel.size = Vector2(620, 150 + rows.size() * 110 + 130)
	panel.position = (vp - panel.size) * 0.5
	add_child(panel)
	var title := UiStyle.label("설정", 52, INK, 0)
	title.size = Vector2(panel.size.x, 80)
	title.position = Vector2(0, 30)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var y := 140.0
	for row in rows:
		var key: String = row[0]
		var name := UiStyle.label(row[1], 38, INK, 0)
		name.position = Vector2(60, y + 18)
		panel.add_child(name)
		var b := Hud.make_button("", UiStyle.GOLD)
		b.size = Vector2(220, 88)
		b.position = Vector2(panel.size.x - b.size.x - 60, y)
		b.pressed.connect(func():
			SaveManager.set_setting(key, not SaveManager.get_setting(key))
			_refresh()
			Audio.play_sfx("ui_tap"))   # 켠 직후엔 들리고, 끈 직후엔 안 들림
		panel.add_child(b)
		toggles[key] = b
		y += 110.0
	var close := Hud.make_button("닫기", Color("#d9c9ad"))
	close.position = Vector2((panel.size.x - close.size.x) * 0.5, panel.size.y - close.size.y - 34)
	close.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		closed.emit()
		queue_free())
	panel.add_child(close)
	SaveManager.settings_changed.connect(_refresh)   # 단축키(F11)로 바뀌어도 창의 글이 따라감
	_refresh()


func _refresh() -> void:
	for key in toggles:
		var on := SaveManager.get_setting(key)
		var b: Button = toggles[key]
		b.text = "켜짐" if on else "꺼짐"
		var c := UiStyle.GOLD if on else Color("#9a8f84")
		b.add_theme_stylebox_override("normal", UiStyle.box(c, c.darkened(0.4), 4, 18))
		b.add_theme_stylebox_override("hover", UiStyle.box(c.lightened(0.1), c.darkened(0.4), 4, 18))
		b.add_theme_stylebox_override("pressed", UiStyle.box(c.darkened(0.15), c.darkened(0.5), 4, 18))
