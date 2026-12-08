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
var export_button: Button
var restore_button: Button   # 체험판 빌드에서만(2026-12-08 — 앱스토어는 한 번 사는 상품에 복원을 요구)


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
	var store_row := Store.is_trial_build()
	panel.size = Vector2(620, 150 + (rows.size() + 1 + int(store_row)) * 110 + 130)   # +1: 플레이 기록 줄, 체험판이면 구매 줄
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
	# 플레이 기록 내보내기(2026-11-26): 클립보드로 복사 + PC면 기록 폴더 열기. 플레이테스트에서 받는 용도
	var log_name := UiStyle.label("플레이 기록", 38, INK, 0)
	log_name.position = Vector2(60, y + 18)
	panel.add_child(log_name)
	export_button = Hud.make_button("복사", Color("#d9c9ad"))
	export_button.size = Vector2(220, 88)
	export_button.position = Vector2(panel.size.x - export_button.size.x - 60, y)
	export_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		var n := PlayLog.export_to_clipboard()
		export_button.text = "%d판 복사" % n)
	panel.add_child(export_button)
	if store_row:
		y += 110.0
		var sc: Dictionary = DataDB.layout["store"]
		var store_name := UiStyle.label(sc["settings_label"], 38, INK, 0)
		store_name.position = Vector2(60, y + 18)
		panel.add_child(store_name)
		restore_button = Hud.make_button(sc["restore"], Color("#d9c9ad"))
		restore_button.size = Vector2(220, 88)
		restore_button.position = Vector2(panel.size.x - restore_button.size.x - 60, y)
		restore_button.pressed.connect(func():
			Audio.play_sfx("ui_tap")
			restore_button.disabled = true
			Store.restore())
		panel.add_child(restore_button)
		Store.changed.connect(_refresh_store)
		Store.failed.connect(func(reason: String):
			if is_instance_valid(restore_button):
				restore_button.disabled = false   # 복원할 구매가 없거나 결제를 못 함 — 다시 누를 수 있게
				restore_button.tooltip_text = str(sc["fail"].get(reason, "")))
		_refresh_store()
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


func _refresh_store() -> void:
	if restore_button == null or not is_instance_valid(restore_button):
		return
	if Store.is_full():
		restore_button.text = DataDB.layout["store"]["settings_owned"]
		restore_button.disabled = true
