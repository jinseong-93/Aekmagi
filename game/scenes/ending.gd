extends Control
## 끝맺음(2026-11-26 출시 전 보완 — 30판을 지켜도 결과 창 하나로 끝났음).
## 마당 셋을 차례로 돌아보고(그 마당 그림·함께한 수호물·물러가는 잡귀·모은 별) → 맺음말 → 만든 사람(크레딧)이
## 아래에서 위로 흐르고 → "끝". 화면을 누르면 다음 장으로, "건너뛰기"는 바로 "끝"으로.
## GameState.ending_credits_only면 만든 사람부터(첫 화면 "만든 사람" 버튼 — 엔진·글꼴 고지를 언제든 볼 수 있게).
## 글·시간·크기는 layout.json ending. 판 결과와 무관(저장된 별을 읽기만).

enum Page { YARD, CLOSING, CREDITS, END }

const INK_BG := Color("#140c0a")
const CREAM := Color("#fff1d0")
const OUTLINE := Color("#3a1a10")

var cfg: Dictionary
var vp: Vector2
var steps: Array = []        # [[Page, 마당 id 또는 ""], …] 차례
var step := -1
var kind: Page = Page.YARD   # 지금 장(테스트용)
var layer: Control           # 지금 장의 노드(장이 바뀌면 통째로 지움)
var skip_button: Button
var back_button: Button      # "끝" 장의 버튼(테스트용)
var credits_box: Control     # 흐르는 크레딧(테스트용)
var _left := 0.0             # 이 장이 저절로 넘어가기까지 남은 실제 초
var _leaving := false


func _ready() -> void:
	cfg = DataDB.layout["ending"]
	vp = get_viewport_rect().size
	var back := ColorRect.new()
	back.color = INK_BG
	back.size = vp
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	if not GameState.ending_credits_only:
		for y in cfg["yards"]:
			if DataDB.layout["yards"].has(y["yard"]):
				steps.append([Page.YARD, y["yard"]])
		steps.append([Page.CLOSING, ""])
	steps.append([Page.CREDITS, ""])
	steps.append([Page.END, ""])
	skip_button = Hud.make_button(cfg["skip_text"], Color("#e8dccb"))
	skip_button.size = Vector2(200, 80)
	skip_button.position = Vector2(vp.x - skip_button.size.x - 40, 36)
	skip_button.z_index = 10
	skip_button.pressed.connect(func(): go_to_step(steps.size() - 1))
	add_child(skip_button)
	next_step()


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			next_step()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if kind != Page.END:
			next_step()
		accept_event()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
		if kind != Page.END:
			next_step()
		else:
			_leave()
		get_viewport().set_input_as_handled()


func next_step() -> void:
	go_to_step(step + 1)


func go_to_step(i: int) -> void:
	i = clampi(i, 0, steps.size() - 1)
	if i == step:
		return
	step = i
	kind = steps[i][0]
	if layer:
		layer.queue_free()
	layer = Control.new()
	layer.size = vp
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	move_child(layer, 1)   # 바탕 위, 건너뛰기 아래
	skip_button.visible = kind != Page.END
	_left = float(cfg["page_sec"])
	match kind:
		Page.YARD:
			_build_yard(steps[i][1])
		Page.CLOSING:
			_build_closing()
		Page.CREDITS:
			_build_credits()
		Page.END:
			_left = 0.0
			_build_end()
	layer.modulate.a = 0.0
	create_tween().tween_property(layer, "modulate:a", 1.0, float(cfg["fade_sec"]))


## 마당 한 장: 그 마당 그림 + 이름 + 한두 줄 + 모은 별 + 함께한 수호물(왼쪽) + 물러가는 잡귀(오른쪽).
func _build_yard(yard: String) -> void:
	var ycfg: Dictionary = DataDB.layout["yards"][yard]
	var path := BattleView.yard_bg_path(ycfg)
	if ResourceLoader.exists(path):
		var bg := TextureRect.new()
		bg.texture = load(path)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		var r := BattleView.bg_rect(bg.texture.get_size(), vp, vp.x, float(ycfg["gate_frac"]), float(ycfg["usable_frac"]))
		bg.position = r.position
		bg.size = r.size
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(bg)
	_shade()
	var text := ""
	for y in cfg["yards"]:
		if y["yard"] == yard:
			text = y["text"]
	var title := _title(str(ycfg["name"]), 84, vp.y * 0.12)
	var body := _text(text, 34, title.position.y + title.size.y + 16.0)
	var stars := stage_stars(yard)
	var st := _text(str(cfg["stars_text"]) % [stars.x, stars.y], 30, body.position.y + body.size.y + 18.0, UiStyle.GOLD)
	st.name = "Stars"
	# 함께한 수호물: 이 마당에서 열린 것(첫 마당은 처음부터 있던 것 포함), 왼쪽에서 오른쪽을 봄
	var anim: Dictionary = DataDB.layout["anim"]
	var px := float(cfg["unit_px"])
	var ground := vp.y * 0.84
	var g_ids := yard_guardians(yard)
	var step_x := px * 1.05
	var left := maxf(UiStyle.safe_left_px(vp) + px * 0.6, vp.x * 0.28 - (g_ids.size() - 1) * step_x * 0.5)   # 왼쪽 절반 가운데에
	for k in g_ids.size():
		var id: String = g_ids[k]
		var u := _unit(id, DataDB.guardians[id]["name"], false, px, Vector2(left + k * step_x, ground + (k % 2) * 22.0), anim)
		u.scale = Vector2.ONE * float(DataDB.layout["guardian_display_scale"].get(id, 1.0))
	# 이 마당의 잡귀: 잠깐 서 있다가 오른쪽으로 물러가며 사라짐
	var s_ids := yard_spirits(yard)
	var right := minf(vp.x - px * 0.7, vp.x * 0.74 + (s_ids.size() - 1) * px * 0.45)   # 오른쪽 절반 가운데에
	var leave := create_tween().set_parallel()
	for k in s_ids.size():
		var id: String = s_ids[k]
		var u := _unit(id, DataDB.spirits[id]["name"], true, px, Vector2(right - k * px * 0.9, ground + (k % 2) * 22.0), anim)
		u.scale = Vector2.ONE * float(DataDB.layout["spirit_display_scale"].get(id, 1.0))
		var d := float(cfg["spirits_leave_delay_sec"]) + k * 0.12
		leave.tween_property(u, "position:x", vp.x + px * 2.0, float(cfg["spirits_leave_sec"])).set_delay(d).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		leave.tween_property(u, "modulate:a", 0.0, float(cfg["spirits_leave_sec"])).set_delay(d)
	_hint()


func _build_closing() -> void:
	var y := vp.y * 0.34
	var t := create_tween()
	for line in cfg["closing"]:
		var l := _text(str(line), 40, y)
		l.modulate.a = 0.0
		t.tween_property(l, "modulate:a", 1.0, 0.9)
		y += 72.0
	_hint()


## 만든 사람: 제목 → (역할 / 이름) → 사용한 소프트웨어(엔진 라이선스 원문 포함)가 아래에서 위로 흐름.
## 다 지나가면 "끝"으로. 이름이 빈 줄은 빼고(아직 안 채운 칸이 화면에 나오지 않게).
func _build_credits() -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size.x = vp.x
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	credits_box = box
	layer.add_child(box)
	_credit_line(box, cfg["credits_title"], int(cfg["credits_head_px"]), UiStyle.GOLD)
	_gap(box, 50)
	for c in cfg["credits"]:
		if str(c["name"]).strip_edges() == "":
			continue
		_credit_line(box, c["role"], int(cfg["credits_role_px"]), Color("#d8a05a"))
		_credit_line(box, c["name"], int(cfg["credits_name_px"]), CREAM)
		_gap(box, 30)
	_gap(box, 40)
	_credit_line(box, cfg["notices_title"], int(cfg["credits_role_px"]), Color("#d8a05a"))
	var small := int(cfg["credits_small_px"])
	_credit_line(box, Engine.get_license_text(), small, Color(CREAM, 0.7), true)
	for n in cfg["notices"]:
		_credit_line(box, n, small, Color(CREAM, 0.7), true)
	box.position = Vector2(0, vp.y)
	box.reset_size()
	var h := box.get_combined_minimum_size().y
	var sec := (vp.y + h) / float(cfg["credits_px_per_sec"])
	_left = sec
	create_tween().tween_property(box, "position:y", -h, sec)


func _build_end() -> void:
	var t := _title(cfg["end_text"], 120, vp.y * 0.26)
	t.pivot_offset = t.size * 0.5
	var n: int = DataDB.balance["stars"].size()
	var total := _text(str(cfg["total_stars_text"]) % [SaveManager.total_stars(), DataDB.stage_order.size() * n], 34,
		t.position.y + t.size.y + 24.0, UiStyle.GOLD)
	total.name = "TotalStars"
	back_button = Hud.make_button(cfg["back_button_menu"] if GameState.ending_credits_only else cfg["back_button"], UiStyle.GOLD)
	back_button.size.x = maxf(back_button.size.x, 380.0)
	back_button.position = Vector2((vp.x - back_button.size.x) * 0.5, vp.y * 0.62)
	back_button.pressed.connect(_leave)
	layer.add_child(back_button)


func _leave() -> void:
	if _leaving:
		return
	_leaving = true
	var to := "res://scenes/main_menu.tscn" if GameState.ending_credits_only else "res://scenes/stage_select.tscn"
	GameState.ending_credits_only = false
	SceneFader.go_to(to)


# ---------------------------------------------------------------- 자료(테스트도 씀)

## 마당의 스테이지 번호 범위 [첫, 끝].
static func yard_range(yard: String) -> Vector2i:
	var lo := 1 << 30
	var hi := -1
	for id in DataDB.stage_order:
		if str(DataDB.get_stage(id).get("yard", "folk")) == yard:
			var n := DataLoader.stage_number(id)
			lo = mini(lo, n)
			hi = maxi(hi, n)
	return Vector2i(lo, hi)


## 이 마당에서 열린 수호물(열린 순서). 첫 마당은 처음부터 있던 것도.
static func yard_guardians(yard: String) -> Array:
	var r := yard_range(yard)
	var out := []
	for id in DataDB.guardians:
		var u := int(DataDB.guardians[id].get("unlock_stage", 1))
		if (u >= r.x or r.x == 1) and u <= r.y:
			out.append(id)
	out.sort_custom(func(a, b): return int(DataDB.guardians[a].get("unlock_stage", 1)) < int(DataDB.guardians[b].get("unlock_stage", 1)))
	return out


## 이 마당에서 처음 나온 잡귀(나온 순서).
static func yard_spirits(yard: String) -> Array:
	var r := yard_range(yard)
	var out := []
	for id in DataDB.spirits:
		var f := int(DataDB.spirits[id].get("first_stage", 0))
		if f >= r.x and f <= r.y:
			out.append(id)
	out.sort_custom(func(a, b): return int(DataDB.spirits[a]["first_stage"]) < int(DataDB.spirits[b]["first_stage"]))
	return out


## 이 마당에서 모은 별 / 받을 수 있는 별.
static func stage_stars(yard: String) -> Vector2i:
	var n: int = DataDB.balance["stars"].size()
	var got := 0
	var total := 0
	for id in DataDB.stage_order:
		if str(DataDB.get_stage(id).get("yard", "folk")) != yard:
			continue
		total += n
		for b in SaveManager.get_stars(id, n):
			got += int(bool(b))
	return Vector2i(got, total)


# ---------------------------------------------------------------- 조각

func _shade() -> void:
	var shade := Polygon2D.new()
	var dark := Color(0.06, 0.03, 0.02, 0.7)
	shade.polygon = PackedVector2Array([Vector2(0, 0), Vector2(vp.x, 0), Vector2(vp.x, vp.y), Vector2(0, vp.y)])
	shade.vertex_colors = PackedColorArray([dark, dark, Color(dark, 0.15), Color(dark, 0.15)])
	layer.add_child(shade)


func _title(text: String, px: int, y: float) -> Label:
	var l := UiStyle.label(text, px, CREAM, 14)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(vp.x, l.get_minimum_size().y)
	l.position = Vector2(0, y)
	layer.add_child(l)
	return l


func _text(text: String, px: int, y: float, color: Color = CREAM) -> Label:
	var w := vp.x * 0.8
	var wrapped := ""
	for line in text.split("\n"):
		wrapped += ("\n" if wrapped != "" else "") + UiStyle.wrap_words(line, UiStyle.FONT_REGULAR, px, w)
	var l := UiStyle.label(wrapped, px, color, 8)
	l.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(vp.x, l.get_minimum_size().y)
	l.position = Vector2(0, y)
	layer.add_child(l)
	return l


func _hint() -> void:
	var l := UiStyle.label(cfg["tap_hint"], 22, Color(CREAM, 0.55), 0)
	l.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(vp.x, 34)
	l.position = Vector2(0, vp.y - 56)
	layer.add_child(l)


func _credit_line(box: VBoxContainer, text: String, px: int, color: Color, wrap := false) -> void:
	var l := UiStyle.label(text, px, color, 0)
	if px < 30:
		l.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = minf(vp.x * 0.7, 1100.0)
		l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(l)


func _gap(box: VBoxContainer, px: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = px
	box.add_child(c)


func _unit(id: String, display_name: String, spirit: bool, px: float, pos: Vector2, anim: Dictionary) -> UnitView:
	var v := UnitView.new()
	v.setup(id, display_name, Color.html(DataDB.layout["placeholder_colors"].get(id, "#888888")), px, spirit, anim)
	v.position = pos
	layer.add_child(v)
	return v
