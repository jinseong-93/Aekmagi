extends Node
## 창 모드 / 전체 화면(PC만). 설정 "fullscreen"을 따라 창을 바꾸고, F11·Alt+Enter로도 바꾼다.
## (2026-11-11 사용자: "창모드같은건 못하나" → "진행해줘" — exe가 1920×1080 창으로 떠서 FHD 모니터에선 전체 화면처럼 보였고 바꿀 방법이 없었음)
## 아이폰 등 모바일에선 아무것도 하지 않는다(설정 창에도 줄이 안 나옴). 처음 뜨는 창 크기는 project.godot의 window override.

const KEY := "fullscreen"

var applied_fullscreen := false   # 마지막으로 창에 적용한 값(테스트·확인용)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # 멈춘 동안에도 단축키가 듣게
	SaveManager.settings_changed.connect(apply)
	apply()


## 이 기기에서 창 모드를 바꿀 수 있나(PC만).
static func supported() -> bool:
	return not OS.has_feature("mobile")


static func mode_for(fullscreen: bool) -> DisplayServer.WindowMode:
	return DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED


## 저장된 설정대로 창을 맞춘다.
func apply() -> void:
	if not supported():
		return
	var want := SaveManager.get_setting(KEY)
	applied_fullscreen = want
	if DisplayServer.get_name() == "headless":
		return   # 화면 없는 실행(테스트)엔 창이 없음
	if DisplayServer.window_get_mode() != mode_for(want):
		DisplayServer.window_set_mode(mode_for(want))


func toggle() -> void:
	if supported():
		SaveManager.set_setting(KEY, not SaveManager.get_setting(KEY))


func _unhandled_key_input(event: InputEvent) -> void:
	if is_toggle_key(event):
		get_viewport().set_input_as_handled()
		toggle()


## F11 또는 Alt+Enter(누르는 순간만, 누르고 있을 때 되풀이는 빼고).
static func is_toggle_key(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return false
	return event.keycode == KEY_F11 or (event.alt_pressed and (event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER))
