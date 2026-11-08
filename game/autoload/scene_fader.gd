extends CanvasLayer
## 화면 전환: 먹빛으로 짧게 어두워졌다가(나가기) → 장면 바꾸기 → 다시 밝아짐(들어오기).
## 장면을 바꾸는 곳은 모두 여기를 거친다(get_tree().change_scene_to_file 직접 호출 금지 — 테스트가 검사).
## 전환 중엔 막이 탭을 막는다(두 번 눌러 두 번 넘어가거나, 사라지는 화면의 버튼이 눌리지 않게).
## 멈춘 동안(메뉴)·느린 화면(승리 슬로모션)에서도 실제 시간으로 돈다. 장면을 바꾸기 직전 멈춤을 푼다.
## 시간·색은 data/layout.json scene_fade.

signal faded_out   # 막이 다 덮인 순간(장면 바꾸기 직전)
signal finished    # 다시 다 밝아진 순간

var busy := false
var curtain: ColorRect
## 실제로 장면을 바꾸는 함수. 테스트는 이걸 바꿔 끼워 GUT 화면이 바뀌지 않게 한다.
var change_fn: Callable = _change_scene
var _tween: Tween


func _ready() -> void:
	layer = 128   # 모든 화면·메뉴·설정 창보다 위
	process_mode = Node.PROCESS_MODE_ALWAYS
	curtain = ColorRect.new()
	curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.color = Color.html(_cfg()["color"])
	curtain.modulate.a = 0.0
	curtain.visible = false
	add_child(curtain)


func _cfg() -> Dictionary:
	return DataDB.layout["scene_fade"]


## path가 ""이면 지금 장면을 다시 불러옴(다시 하기·다음 판).
func go_to(path: String) -> void:
	if busy:
		return
	busy = true
	var c := _cfg()
	curtain.visible = true
	curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	if _tween:
		_tween.kill()
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_property(curtain, "modulate:a", 1.0, float(c["out_sec"])).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_swap.bind(path))
	_tween.tween_property(curtain, "modulate:a", 0.0, float(c["in_sec"])).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_done)


func reload() -> void:
	go_to("")


func _swap(path: String) -> void:
	faded_out.emit()
	get_tree().paused = false
	change_fn.call(path)


func _change_scene(path: String) -> void:
	if path == "":
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(path)


func _done() -> void:
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curtain.visible = false
	busy = false
	finished.emit()
