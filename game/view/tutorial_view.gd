class_name TutorialView
extends Control
## 첫 스테이지 안내(data/tutorial.json). 시뮬레이션은 멈추지 않고 건드리지도 않는다 —
## sim 시그널(배치·줍기)을 듣고 다음 단계로 넘어가며, 말풍선·카드 테두리·줄 빛만 그린다.
## 순서를 건너뛰어 해도 된다: 이미 한 행동은 기억해 두었다가 그 단계가 오면 바로 넘긴다.

signal finished(skipped: bool)

var cfg: Dictionary
var step := -1
var _sim: BattleSim
var _lay: BattleLayout
var _hud: Hud
var _done_events := {}      # "place:haetae" / "collect" → true
var _time_left := 0.0
var _bubble: Panel
var _text: Label
var _skip: Button
var _card_frame: Panel
var _lane_band: ColorRect
var _frame_card := ""
var _follow_spirit_lane := false
var _pulses: Array[Tween] = []


func setup(sim: BattleSim, lay: BattleLayout, hud: Hud, config: Dictionary) -> void:
	_sim = sim
	_lay = lay
	_hud = hud
	cfg = config
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()
	# 메서드로 연결: 이 노드가 사라지면 연결도 같이 끊긴다(람다는 남아서 오류를 낸다)
	_sim.guardian_placed.connect(_on_placed)
	_sim.drop_removed.connect(_on_drop_removed)
	_sim.battle_ended.connect(_on_battle_ended)
	_sim.spirit_spawned.connect(func(_s): _record("spirit"))
	_sim.amakki_used.connect(func(_row): _record("amakki"))
	_go(0)


func _on_placed(g: BattleSim.Guardian) -> void:
	_record("place:" + g.def_id)


func _on_drop_removed(_d: BattleSim.Drop, collected: bool) -> void:
	if collected:
		_record("collect")


## 판이 끝나면 안내만 치움(안 끝낸 튜토리얼은 다음 판에 다시 나옴).
func _on_battle_ended(_won: bool, _row: int) -> void:
	_close(false, false)


## 튜토리얼을 보여 줄 판인지: 설정된 스테이지 + 아직 안 깸 + 아직 안 봄.
## config에 done_key가 있으면 짧은 안내(lesson) — 끝남 표시를 따로 저장한다.
static func should_show(stage_id: String, config: Dictionary) -> bool:
	return not config.is_empty() and config.get("stage", "") == stage_id \
		and not SaveManager.is_cleared(stage_id) and not _is_done(config)


static func _is_done(config: Dictionary) -> bool:
	var key := str(config.get("done_key", ""))
	return SaveManager.is_lesson_done(key) if key != "" else SaveManager.is_tutorial_done()


## tutorial.json의 lessons 중 이 스테이지에 띄울 짧은 안내(말풍선 모양은 튜토리얼 것을 그대로 씀). 없으면 빈 Dictionary.
## (2026-11-17: 2판 장승 — 벽 없이 공격수부터 놓으면 2판부터 지는데, 소개 한 줄뿐이었음)
static func lesson_for(stage_id: String, config: Dictionary) -> Dictionary:
	for l in config.get("lessons", []):
		var c := config.duplicate()
		c.erase("lessons")
		c["stage"] = l["stage"]
		c["steps"] = l["steps"]
		c["done_key"] = l["id"]
		c["bonus_amakki"] = 0
		if should_show(stage_id, c):
			return c
	return {}


func current_text() -> String:
	return _text.text.replace("\n", " ") if _text else ""   # 직접 넣은 줄바꿈은 빼고 원문으로


func skip() -> void:
	_close(true, true)


func _build() -> void:
	var c := Color.html(cfg["highlight_color"])
	_lane_band = ColorRect.new()
	_lane_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lane_band.color = Color(c, 0.32)
	_lane_band.visible = false
	add_child(_lane_band)

	_card_frame = Panel.new()
	_card_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_frame.add_theme_stylebox_override("panel", UiStyle.box(Color.TRANSPARENT, c, 6, 18))
	_card_frame.visible = false
	add_child(_card_frame)

	var w := float(cfg["bubble_width_px"])
	_bubble = Panel.new()
	_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE   # 말풍선 밑의 칸도 그대로 누를 수 있게
	_bubble.add_theme_stylebox_override("panel", UiStyle.box(Color(0.1, 0.06, 0.05, 0.9), c, 3, 18))
	_bubble.size = Vector2(w, 100)
	_bubble.position = Vector2((_lay.viewport_size.x - w) * 0.5, float(_lay.L["card_bar_px"]) + float(cfg["bubble_top_gap_px"]))
	add_child(_bubble)
	_text = UiStyle.label("", int(cfg["text_size"]), UiStyle.TEXT, 0)
	_text.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	_text.position = Vector2(24, 16)
	_text.size = Vector2(w - 48, 0)   # 폭은 줄바꿈 기준으로만 씀
	_bubble.add_child(_text)

	_skip = Hud.make_button(cfg["skip_text"], Color("#5a4636"))
	_skip.add_theme_font_size_override("font_size", 24)
	_skip.size = Vector2(160, 56)
	_skip.pressed.connect(skip)
	add_child(_skip)


func _record(event: String) -> void:
	_done_events[event] = true
	_check()


func _event_of(s: Dictionary) -> String:
	match s["wait"]:
		"place":
			return "place:" + str(s["card"])
		"collect":
			return "collect"
		"spirit":
			return "spirit"   # 첫 잡귀가 나옴
		"amakki":
			return "amakki"   # 액막이를 실제로 써 봄(2026-11-13 "게임이 불친절하다" — 글로만 알려 줬음)
	return ""


func _check() -> void:
	while step >= 0 and step < cfg["steps"].size():
		var key := _event_of(cfg["steps"][step])
		if key == "" or not _done_events.has(key):
			return
		_go(step + 1)


func _go(i: int) -> void:
	step = i
	if step >= cfg["steps"].size():
		_close(true, false)
		return
	var s: Dictionary = cfg["steps"][step]
	# 어절 단위로 직접 줄바꿈 + 높이도 글꼴로 잼(Label은 그려지기 전엔 1줄로 나옴)
	var font_px := int(cfg["text_size"])
	_text.text = UiStyle.wrap_words(s["text"], UiStyle.FONT_REGULAR, font_px, _text.size.x)
	var text_h := UiStyle.FONT_REGULAR.get_multiline_string_size(_text.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).y
	_text.size.y = text_h
	_bubble.size.y = _text.position.y * 2.0 + text_h
	_skip.position = Vector2(_bubble.position.x + _bubble.size.x - _skip.size.x, _bubble.position.y + _bubble.size.y + 10.0)
	_time_left = float(s.get("sec", 0.0)) if s["wait"] == "time" else 0.0

	_frame_card = str(s.get("card", ""))
	if s.get("tool", "") == "amakki":
		_frame_card = UiStyle.AMAKKI_TOOL   # 카드 대신 액막이 버튼을 강조
	_card_frame.visible = _frame_card != "" and _hud.card_rect(_frame_card).size != Vector2.ZERO
	_follow_spirit_lane = bool(s.get("spirit_lane", false))
	_lane_band.visible = s.has("lane") and int(s["lane"]) < _sim.rows
	if _lane_band.visible:
		_band_to_row(int(s["lane"]))
	_update_spirit_lane()
	_pulse()
	_check()   # 이미 해 둔 행동이면 바로 다음으로


func _band_to_row(row: int) -> void:
	var r0 := _lay.cell_rect(row, 0)
	var r1 := _lay.cell_rect(row, _sim.cols - 1)
	_lane_band.position = r0.position
	_lane_band.size = Vector2(r1.end.x - r0.position.x, r0.size.y)


## spirit_lane 단계: 담장에 가장 가까운 잡귀가 있는 줄을 따라가며 강조(잡귀가 없으면 숨김). 보여 주기만 함.
func _update_spirit_lane() -> void:
	if not _follow_spirit_lane:
		return
	var row := -1
	var best := INF
	for sp in _sim.spirits:
		if sp.alive and sp.x < best:
			best = sp.x
			row = sp.row
	_lane_band.visible = row >= 0
	if row >= 0:
		_band_to_row(row)


func _pulse() -> void:
	var half := float(cfg["pulse_sec"]) * 0.5
	for old in _pulses:
		old.kill()
	_pulses.clear()
	for n: CanvasItem in [_card_frame, _lane_band]:
		n.modulate.a = 1.0
		var t: Tween = n.create_tween().set_loops()
		t.tween_property(n, "modulate:a", 0.35, half)
		t.tween_property(n, "modulate:a", 1.0, half)
		_pulses.append(t)


func _process(delta: float) -> void:
	if _card_frame.visible:
		_card_frame.position = _hud.card_rect(_frame_card).grow(8).position   # 고른 카드는 위로 올라가므로 따라감
		_card_frame.size = _hud.card_rect(_frame_card).grow(8).size
	_update_spirit_lane()
	if _time_left > 0.0:
		_time_left -= delta
		if _time_left <= 0.0:
			_go(step + 1)


func _close(mark_done: bool, skipped: bool) -> void:
	if is_queued_for_deletion():
		return
	if mark_done:
		var key := str(cfg.get("done_key", ""))
		if key != "":
			SaveManager.mark_lesson_done(key)
		else:
			SaveManager.mark_tutorial_done()
	finished.emit(skipped)
	queue_free()
