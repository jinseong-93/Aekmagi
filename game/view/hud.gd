class_name Hud
extends Control
## 상단 카드바(부적 수·카드·잡귀 진행), 큰 웨이브 경고, 승리/패배 화면.
## 버튼 입력은 시그널로 battle.gd에 넘긴다. 판정 없음.

signal fast_pressed
signal card_pressed(card_id: String)
signal retry_pressed
signal next_pressed
signal select_pressed
signal unlock_pressed     # 체험판 마지막 무료 판을 이긴 결과 창의 "전체 열기"(2026-12-08)
signal ending_pressed     # 모든 마당을 지킨 결과 창의 "끝맺음"(2026-11-26)
signal menu_pressed      # 카드바 오른쪽 ≡ 버튼: 잠깐 멈춤 메뉴 열기
signal resume_pressed
signal settings_pressed
signal help_pressed      # 멈춤 메뉴의 도움말
signal main_pressed
signal skip_requested   # 결과 연출 도중 탭: 연출을 바로 끝냄(battle.gd가 슬로모션도 끔)

var sim: BattleSim
var lay: BattleLayout
var _talisman_label: Label
var _talisman_box: Panel
var _cards: Array[CardView] = []
var _remove_button: CardView
var amakki_button: CardView
var _hint_time := 0.0
var _tip: Panel
var _progress_label: Label
var _progress_fill: ColorRect
var _progress_w := 0.0
var _selected := ""
var _shown_talisman := 0
var _count_tween: Tween
const MENU_Z := 100
const BOX_DARK := Color("#241712")   # 카드바 작은 칸(부적 수·빨리 감기·메뉴)의 진한 바탕
var menu_button: Button
var fast_button: Button   # 빨리 감기(▶▶, 켜면 금빛)
var fast_fill: Panel      # 나무 틀 안 바탕(틀 그림이 있을 때만) — 켜면 이것이 금빛
var _fast_icon: FastIcon
var pause_menu: Control   # 열려 있을 때만(닫으면 null)
var pause_panel: Panel    # 멈춤 메뉴의 창(테스트용, 메뉴와 함께 지워짐)
const PAUSE_INK := Color("#3a2418")
const PAUSE_SECONDARY := Color("#d9c9ad")   # 한지 위 보조 버튼(결과 창 "마당 고르기"와 같은 색)


func setup(battle: BattleSim, layout: BattleLayout) -> void:
	sim = battle
	lay = layout
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_bar()
	sim.talisman_changed.connect(_on_talisman_changed)
	sim.big_wave_warning.connect(show_banner)
	_shown_talisman = sim.talisman
	_talisman_label.text = str(sim.talisman)


var bar_panel: Panel   # 카드바 바탕(테스트용)


func _build_bar() -> void:
	var bar_h := float(lay.L["card_bar_px"])
	var bar := Panel.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# 나무 들보 + 단청 띠 그림(2026-11-10 사용자: "B 하나씩 진행하자" ④). 없으면 반투명 단색 + 금줄.
	var wood := UiStyle.skin_box("bar_skin")
	bar.add_theme_stylebox_override("panel", wood if wood else UiStyle.box(Color(UiStyle.BAR_BG, float(lay.L["scene"]["bar_alpha"])), Color.TRANSPARENT, 0, 0))
	bar.size = Vector2(lay.viewport_size.x, bar_h)
	add_child(bar)
	bar_panel = bar
	if wood:
		_build_bar_items(bar_h)
		return
	var line := ColorRect.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.color = UiStyle.BAR_LINE
	line.size = Vector2(lay.viewport_size.x, 4)
	line.position = Vector2(0, bar_h - 4)
	add_child(line)
	_build_bar_items(bar_h)


func _build_bar_items(bar_h: float) -> void:
	var card_size := Vector2(lay.L["card_size_px"]["w"], lay.L["card_size_px"]["h"])
	var top := (bar_h - card_size.y) * 0.5
	var x := lay.safe_left + 16.0

	# 부적 수
	_talisman_box = Panel.new()
	_talisman_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_talisman_box.add_theme_stylebox_override("panel", UiStyle.box(BOX_DARK, UiStyle.BAR_LINE, 3, 14))
	_talisman_box.size = Vector2(176, card_size.y)
	_talisman_box.position = Vector2(x, top)
	_talisman_box.pivot_offset = _talisman_box.size * 0.5
	add_child(_talisman_box)
	UiStyle.add_wood_frame(_talisman_box, BOX_DARK)   # 카드와 같은 나무 틀(없으면 위의 단색 상자 그대로)
	var icon := DropView.new()
	icon.setup(58.0)
	icon.position = Vector2(_talisman_box.size.x * 0.5, 44)
	_talisman_box.add_child(icon)
	_talisman_label = UiStyle.label("0", 40, UiStyle.TEXT, 6)
	_talisman_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_talisman_label.size = Vector2(_talisman_box.size.x, 52)
	_talisman_label.position = Vector2(0, card_size.y - 64)
	_talisman_box.add_child(_talisman_label)
	x += _talisman_box.size.x + 24.0

	# 카드
	for card_id in sim.stage["cards"]:
		var c := CardView.new()
		c.setup(card_id, sim.guardian_defs[card_id], lay.placeholder_color(card_id), card_size)
		c.position.x = x
		c.set_base_y(top)
		c.pressed.connect(func(id):
			Audio.play_sfx("ui_tap")
			card_pressed.emit(id))
		add_child(c)
		_cards.append(c)
		x += card_size.x + 16.0

	# 거두기 (카드와 조금 떨어뜨림)
	x += 16.0
	_remove_button = CardView.new()
	_remove_button.setup_tool(UiStyle.REMOVE_TOOL, Lang.t("거두기"), card_size)
	_remove_button.position.x = x
	_remove_button.set_base_y(top)
	_remove_button.pressed.connect(func(id):
		Audio.play_sfx("ui_tap")
		card_pressed.emit(id))
	add_child(_remove_button)

	# 액막이(거두기 옆): 부적 그림 + 남은 횟수. 누르고 줄을 고르면 그 줄의 잡귀를 한 번에
	x += card_size.x + 16.0
	var amakki_icon := TalismanIconView.new()
	amakki_icon.setup(lay.L["amakki"])
	amakki_button = CardView.new()
	amakki_button.setup_tool(UiStyle.AMAKKI_TOOL, _amakki_text(), card_size, amakki_icon)
	amakki_button.position.x = x
	amakki_button.set_base_y(top)
	amakki_button.pressed.connect(func(id):
		Audio.play_sfx("ui_tap")
		card_pressed.emit(id))
	add_child(amakki_button)

	# 메뉴 버튼 (맨 오른쪽): 선 세 개 아이콘(글꼴에 ≡ 기호가 없어 직접 그림)
	var mb := float(lay.L["menu_button_px"])
	menu_button = Button.new()
	menu_button.size = Vector2(mb, mb)
	menu_button.position = Vector2(lay.viewport_size.x - mb - 24.0, (bar_h - mb) * 0.5)
	menu_button.add_theme_stylebox_override("normal", UiStyle.box(BOX_DARK, UiStyle.BAR_LINE, 3, 14))
	menu_button.add_theme_stylebox_override("hover", UiStyle.box(Color("#3a271d"), UiStyle.BAR_LINE, 3, 14))
	menu_button.add_theme_stylebox_override("pressed", UiStyle.box(Color("#120b08"), UiStyle.BAR_LINE, 3, 14))
	menu_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	UiStyle.add_wood_frame(menu_button, BOX_DARK)
	for i in 3:
		var line_bar := ColorRect.new()
		line_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line_bar.color = UiStyle.TEXT
		line_bar.size = Vector2(mb * 0.46, mb * 0.07)
		line_bar.position = Vector2(mb * 0.27, mb * (0.3 + 0.18 * i))
		menu_button.add_child(line_bar)
	menu_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		menu_pressed.emit())
	add_child(menu_button)

	# 빨리 감기 (메뉴 버튼 왼쪽): ▶▶ 그림(글꼴에 기호가 없을 수 있어 직접 그림)
	fast_button = Button.new()
	fast_button.size = Vector2(mb, mb)
	fast_button.position = Vector2(menu_button.position.x - mb - 16.0, menu_button.position.y)
	fast_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_fast_icon = FastIcon.new()
	_fast_icon.size = fast_button.size
	_fast_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fast_button.add_child(_fast_icon)
	fast_fill = UiStyle.add_wood_frame(fast_button, BOX_DARK)
	fast_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		fast_pressed.emit())
	add_child(fast_button)
	set_fast(false)

	# 잡귀 진행 (빨리 감기 버튼 왼쪽)
	_progress_w = 230.0   # 마당 2에서 카드 6장 + 거두기 + 액막이가 들어가게(2026-11-09 300→230)
	var px := fast_button.position.x - _progress_w - 32.0
	_progress_label = UiStyle.label("", 26, UiStyle.TEXT, 4)
	_progress_label.size = Vector2(_progress_w, 40)
	_progress_label.position = Vector2(px, bar_h * 0.5 - 44)
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_progress_label)
	var back := ColorRect.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.color = Color(0, 0, 0, 0.5)
	back.size = Vector2(_progress_w, 16)
	back.position = Vector2(px, bar_h * 0.5 + 6)
	add_child(back)
	_progress_fill = ColorRect.new()
	_progress_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_progress_fill.color = Color("#9a86d8")
	_progress_fill.size = Vector2(0, 16)
	back.add_child(_progress_fill)


## 빨리 감기 버튼 모양: 켜면 금빛 바탕 + 진한 화살표, 끄면 메뉴 버튼과 같은 어두운 바탕.
## 나무 틀 그림이 있으면 틀은 그대로 두고 틀 안 바탕만 바뀐다.
func set_fast(on: bool) -> void:
	var bg := UiStyle.GOLD if on else BOX_DARK
	if fast_fill:
		UiStyle.set_wood_fill(fast_fill, bg)
	else:
		var line := UiStyle.GOLD.darkened(0.35) if on else UiStyle.BAR_LINE
		fast_button.add_theme_stylebox_override("normal", UiStyle.box(bg, line, 3, 14))
		fast_button.add_theme_stylebox_override("hover", UiStyle.box(bg.lightened(0.08), line, 3, 14))
		fast_button.add_theme_stylebox_override("pressed", UiStyle.box(bg.darkened(0.2), line, 3, 14))
	_fast_icon.color = Color("#3a2418") if on else UiStyle.TEXT
	_fast_icon.queue_redraw()


class FastIcon extends Control:
	var color := Color.WHITE

	func _draw() -> void:
		var s := size
		for k in 2:   # 삼각형 두 개(▶▶)
			var x0 := s.x * (0.24 + 0.24 * k)
			draw_colored_polygon(PackedVector2Array([Vector2(x0, s.y * 0.3), Vector2(x0 + s.x * 0.26, s.y * 0.5), Vector2(x0, s.y * 0.7)]), color)


## 정보 창: 카드를 고르면 그 수호물, 놓인 수호물·잡귀를 누르면 그것의 이름·수치·설명.
## (2026-11-08 사용자: "건설하기 전에 클릭 한 시점에 해당 건물의 정보가 나오면 좋겠어 … 적을 눌러도 마찬가지로")
## 놓인 것·잡귀는 체력이 실시간으로 바뀌고, 사라지면 창도 닫힘.
var info_unit = null          # 보고 있는 BattleSim.Guardian / Spirit (카드면 null)
var _info_line: Label
var _stat_line: Label
var _info_is_spirit := false


func show_card_info(card_id: String) -> void:
	var def: Dictionary = sim.guardian_defs[card_id]
	var speed := float(sim.balance["game_speed"])
	var line := card_line(def, speed)
	var r := card_rect(card_id)
	var stats := stat_line(def, false, speed)
	_build_info(def["name"], line, def["desc"], Vector2(r.position.x, float(lay.L["card_bar_px"]) + 8.0), stats)
	info_unit = null


## unit_rect: 그 유닛이 화면에서 차지하는 영역(창을 그 위나 아래에 띄움).
func show_unit_info(unit, is_spirit: bool, unit_rect: Rect2) -> void:
	var def: Dictionary = sim.spirit_defs[unit.def_id] if is_spirit else sim.guardian_defs[unit.def_id]
	_build_info(def["name"], _hp_line(unit), def["desc"], Vector2.ZERO, stat_line(def, is_spirit, float(sim.balance["game_speed"])))
	info_unit = unit
	_info_is_spirit = is_spirit
	# 유닛 위에 띄우고, 위가 모자라면(카드바와 겹치면) 아래에
	var pos := Vector2(unit_rect.get_center().x - _tip.size.x * 0.5, unit_rect.position.y - _tip.size.y - 8.0)
	if pos.y < float(lay.L["card_bar_px"]) + 4.0:
		pos.y = unit_rect.end.y + 8.0
	pos.x = clampf(pos.x, 16.0, lay.viewport_size.x - _tip.size.x - 16.0)
	pos.y = clampf(pos.y, 0.0, lay.viewport_size.y - _tip.size.y - 4.0)
	_tip.position = pos


func hide_info() -> void:
	if _tip and is_instance_valid(_tip):
		_tip.queue_free()
	_tip = null
	info_unit = null


## 카드 기본 수치 한 줄(전투 정보 창·출진 준비 설명 창이 같이 씀). 시간은 실제 초(게임 속도로 나눔).
static func card_line(def: Dictionary, speed: float) -> String:
	return Lang.t("부적 %d · 다시 놓기 %.1f초 · 체력 %d") % [int(def["cost"]), float(def["cooldown_sec"]) / speed, int(def["hp"])]


## 공격 수치 한 줄(2026-11-08 사용자: "각 건물을 눌럿을때 데미지도 표시해줬으면 좋겠어").
## 데이터의 능력 조각에서 만든다 — 새 수호물도 데이터만 넣으면 나옴. 시간은 실제 초(게임 속도로 나눔).
static func stat_line(def: Dictionary, is_spirit: bool, speed: float) -> String:
	if is_spirit:
		return Lang.t("무는 힘 초당 %d") % roundi(float(def["attack_dps"]) * speed)
	var parts: PackedStringArray = []
	for a in def.get("abilities", []):
		match a["type"]:
			"shoot":
				parts.append(Lang.t("피해 %d · %.1f초마다") % [int(a["damage"]), float(a["interval_sec"]) / speed])
			"slow":
				parts.append(Lang.t("맞으면 %.0f초간 %d%% 속도") % [float(a["duration_sec"]) / speed, roundi(float(a["factor"]) * 100.0)])
			"smash":
				var w := int(a["radius_cells"]) * 2 + 1
				parts.append(Lang.t("피해 %d · 주변 %d×%d 한 번") % [int(a["damage"]), w, w])
			"produce":
				parts.append(Lang.t("부적 %d · %.1f초마다") % [int(a["amount"]), float(a["interval_sec"]) / speed])
			"salt":
				parts.append(Lang.t("소금 피해 %d · %.1f초마다 · 가까이만") % [int(a["damage"]), float(a["interval_sec"]) / speed])
			"thorns":
				parts.append(Lang.t("무는 힘의 %d%% 되돌려줌") % roundi(float(a["reflect_ratio"]) * 100.0))
			"count_stop":
				parts.append(Lang.t("처음 문 잡귀 %.1f초 멈춤") % (float(a["stun_sec"]) / speed))
			"reveal":
				parts.append(Lang.t("둔갑 꿰뚫기 %d줄") % (int(a["row_span"]) * 2 + 1))   # 자기 줄 + 위아래(칸은 줄 전체라 안 씀 — 한 줄에 들어가게)
			"mirror":
				parts.append(Lang.t("앞 %d칸 불귀신 %.1f초 멈춤(%.0f초마다) · 불에 안 탐") % [roundi(float(a["range_cells"])), float(a["stun_sec"]) / speed, float(a["repeat_sec"]) / speed])
			"ward":
				parts.append(Lang.t("둘레 3×3 병 막기 · 역신 밀어내기"))
	if parts.is_empty():
		return Lang.t("공격 없음 · 버티기")
	return " · ".join(parts)


func _hp_line(unit) -> String:
	return Lang.t("체력 %d / %d") % [ceili(maxf(unit.hp, 0.0)), ceili(unit.max_hp)]


func _build_info(title: String, line: String, desc_src: String, pos: Vector2, stats: String = "") -> void:
	hide_info()
	_tip = Panel.new()
	_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tip.add_theme_stylebox_override("panel", UiStyle.box(Color(0.12, 0.08, 0.06, 0.95), UiStyle.GOLD, 3, 14))
	_tip.size = Vector2(580, 150)   # 영어 능력 줄(드므)이 한 줄에 들어가는 폭(2026-12-08)
	_tip.position = Vector2(clampf(pos.x, 16.0, lay.viewport_size.x - _tip.size.x - 16.0), pos.y)
	var name := UiStyle.label(title, 32, UiStyle.GOLD, 0)
	name.position = Vector2(18, 10)
	_tip.add_child(name)
	_info_line = UiStyle.label(line, 22, UiStyle.TEXT_DIM, 0)
	_info_line.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	_info_line.position = Vector2(18, 52)
	_tip.add_child(_info_line)
	var desc_y := 84.0
	_stat_line = null
	if stats != "":
		# 청사초롱처럼 능력이 여럿이면 길어짐 → 창 폭에서 줄바꿈하고 그 높이만큼 설명을 내림
		var stat_text := UiStyle.wrap_words(stats, UiStyle.FONT_REGULAR, 22, _tip.size.x - 36)
		_stat_line = UiStyle.label(stat_text, 22, Color("#ffcf8a"), 0)
		_stat_line.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		_stat_line.position = Vector2(18, 80)
		_tip.add_child(_stat_line)
		desc_y = 84.0 + UiStyle.FONT_REGULAR.get_multiline_string_size(stat_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).y
	var desc_text := UiStyle.wrap_words(desc_src, UiStyle.FONT_REGULAR, 24, _tip.size.x - 36)
	var desc := UiStyle.label(desc_text, 24, UiStyle.TEXT, 0)
	desc.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	desc.position = Vector2(18, desc_y)
	_tip.add_child(desc)
	# 설명이 이 폭에서 몇 줄인지 글꼴로 직접 재서 창 높이를 정함(글자가 창 밖으로 넘치지 않게 — QA ui_text_no_overflow).
	# Label의 줄 수는 화면에 그려지기 전엔 1줄로 나와서 쓰지 않는다(2026-11-08 확인).
	var text_h := UiStyle.FONT_REGULAR.get_multiline_string_size(desc_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).y
	_tip.size.y = desc.position.y + text_h + 16.0
	add_child(_tip)
	_tip.modulate.a = 0.0
	create_tween().tween_property(_tip, "modulate:a", 1.0, 0.12)


func _update_info() -> void:
	if info_unit == null or _tip == null:
		return
	if not info_unit.alive:
		hide_info()   # 보던 유닛이 사라지면 창도 닫음
		return
	_info_line.text = _hp_line(info_unit)


## 부적 카운터 위치(주운 부적이 날아갈 곳).
## 카드의 화면 영역(튜토리얼 강조용). 없는 카드면 빈 Rect2.
func card_rect(card_id: String) -> Rect2:
	if card_id == UiStyle.AMAKKI_TOOL:
		return Rect2(amakki_button.position, amakki_button.size)
	for c in _cards:
		if c.card_id == card_id:
			return Rect2(c.position, c.size)
	return Rect2()


func talisman_target() -> Vector2:
	return _talisman_box.position + Vector2(_talisman_box.size.x * 0.5, 44)


## 뚫릴 듯한 줄이 있고 액막이가 남았으면 액막이 버튼에 붉은 맥박 테두리(이미 고른 중이면 안 함).
func _update_amakki_hint() -> void:
	var cfg: Dictionary = lay.L["lane_warning"]
	var d := 0.0
	for v in LaneWarningView.lane_danger(sim, float(cfg["start_cells"])):
		d = maxf(d, v)
	var show := sim.amakki_left > 0 and d >= float(cfg["amakki_hint_danger"]) and _selected != UiStyle.AMAKKI_TOOL
	_hint_time = _hint_time + get_process_delta_time() if show else 0.0
	amakki_button.set_alert(LaneWarningView.pulse(_hint_time, d, cfg) if show else 0.0)


func set_selected(card_id: String) -> void:
	_selected = card_id


func _process(_delta: float) -> void:
	for c in _cards:
		var def: Dictionary = sim.guardian_defs[c.card_id]
		var cd: float = sim.card_cooldowns.get(c.card_id, 0.0)
		var ratio := cd / float(def["cooldown_sec"]) if float(def["cooldown_sec"]) > 0.0 else 0.0
		c.refresh(ratio, sim.talisman >= int(def["cost"]), c.card_id == _selected)
	_remove_button.refresh(0.0, true, _selected == UiStyle.REMOVE_TOOL)
	amakki_button.set_tool_text(_amakki_text())
	amakki_button.refresh(0.0, sim.amakki_left > 0, _selected == UiStyle.AMAKKI_TOOL)
	_update_amakki_hint()
	var total := sim.spirits_total_known()
	var gone := sim.spirits_defeated
	_progress_label.text = Lang.t("물리친 잡귀 %d / %d") % [gone, total]
	_progress_fill.size.x = _progress_w * float(gone) / maxf(total, 1)
	_update_info()


func _amakki_text() -> String:
	return Lang.t("액막이 %d") % sim.amakki_left


func _on_talisman_changed(amount: int) -> void:
	var up := amount > _shown_talisman
	var from := _shown_talisman
	_shown_talisman = amount
	# 숫자가 바로 바뀌지 않고 세어 올라감(쓸 때는 빠르게 내려감)
	if _count_tween and _count_tween.is_running():
		_count_tween.kill()
	_count_tween = create_tween()
	var sec: float = float(lay.L["anim"]["count_up_sec"]) * (1.0 if up else 0.5)
	_count_tween.tween_method(func(v: float): _talisman_label.text = str(int(round(v))), float(from), float(amount), sec)
	if up:
		var t := create_tween()
		_talisman_box.scale = Vector2(1.08, 1.08)
		t.tween_property(_talisman_box, "scale", Vector2.ONE, 0.15)


## 부적이 모자라 배치 실패 시 부적 칸을 흔들어 원인을 보여 준다.
func shake_talisman() -> void:
	var base := _talisman_box.position
	var t := create_tween()
	for dx in [-10.0, 10.0, -6.0, 6.0, 0.0]:
		t.tween_property(_talisman_box, "position", base + Vector2(dx, 0), 0.04)
	_talisman_label.add_theme_color_override("font_color", UiStyle.DANGER)
	t.tween_callback(func(): _talisman_label.add_theme_color_override("font_color", UiStyle.TEXT))


func show_banner(text: String) -> void:
	Haptics.buzz("big_wave", lay.L)
	Audio.play_sfx("big_wave")
	if gate_fog:
		_thicken_gate_fog()
	var band := ColorRect.new()
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.color = Color(0.08, 0.04, 0.12, 0.75)
	band.size = Vector2(lay.viewport_size.x, 150)
	band.position = Vector2(0, lay.viewport_size.y * 0.5 - 75)
	var l := UiStyle.label(text, 72, Color("#e9ddff"), 10)
	l.size = band.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	band.add_child(l)
	add_child(band)
	band.modulate.a = 0.0
	l.scale = Vector2(1.3, 1.3)
	l.pivot_offset = band.size * 0.5
	var t := create_tween()
	t.tween_property(band, "modulate:a", 1.0, 0.25)
	t.parallel().tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.2)
	t.tween_property(band, "modulate:a", 0.0, 0.4)
	t.tween_callback(band.queue_free)


## 큰 웨이브: 대문 쪽(그리드 오른쪽 끝부터 화면 끝까지) 보라 안개가 짙어졌다 걷힘.
## 조각 배경 마당은 BattleView의 부드러운 안개(gate_surge)가 대신하므로 끈다(battle.gd가 정함) — 이 띠는 가로 경계선이 보임.
var gate_fog := true


func _thicken_gate_fog() -> void:
	var anim: Dictionary = lay.L["anim"]
	var g := Gradient.new()
	g.set_color(0, Color(0.35, 0.22, 0.55, 0.0))
	g.set_color(1, Color(0.35, 0.22, 0.55, 1.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 4
	var fog := TextureRect.new()
	fog.texture = tex
	fog.stretch_mode = TextureRect.STRETCH_SCALE
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x0 := lay.grid_rect().position.x + lay.grid_rect().size.x * 0.55
	fog.position = Vector2(x0, lay.grid_top())
	fog.size = Vector2(lay.viewport_size.x - x0, lay.grid_rect().size.y)
	fog.modulate.a = 0.0
	add_child(fog)
	move_child(fog, 0)  # 카드바·글자보다 뒤
	var t := create_tween()
	t.tween_property(fog, "modulate:a", anim["big_wave_fog_alpha"], anim["big_wave_fog_in_sec"])
	t.tween_interval(anim["big_wave_fog_hold_sec"])
	t.tween_property(fog, "modulate:a", 0.0, anim["big_wave_fog_out_sec"])
	t.tween_callback(fog.queue_free)


## 결과 패널(한지 + 도장). info: { has_next: bool, unlocked_ids: Array[String] } — battle.gd가 채워 준다.
## 2026-11-08 다듬기: 마당 고르기와 같은 한지 카드, 이기면 붉은 "지킴" 도장이 쾅, 지면 먹색 "뚫림" 도장.
## 물리친 잡귀·남은 액막이, 새 수호물은 그림과 이름으로.
var result_panel: Panel   # 테스트·확인용


var result_stars: Array[StarIcon] = []   # 결과 패널의 별(테스트용)
var result_hint: Label                   # 졌을 때 힌트 한 줄(없으면 null)
var result_kind := ""                    # "win" | "yard_done" | "all_done" | "challenge" | "lose" (테스트·확인용)
const HINT_PX := 28
const GOLD_WIDE_W := 380.0               # 다섯 글자("마당 고르기")가 들어가는 금빛 버튼 폭
const HINT_GAP := 4.0                    # 힌트 높이에 더해 창을 키우는 만큼(버튼과의 간격)


func show_result(won: bool, info: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.0)
	dim.size = lay.viewport_size
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)

	var unlocked: Array = info.get("unlocked_ids", [])
	var stars: Array = info.get("stars", [])        # 이번 판에 받은 별(조건마다 bool) — 이길 때만
	var star_h := 118.0 if won and not stars.is_empty() else 0.0
	var paper := Color("#f1e2bf")
	var ink := Color("#3a2418")
	var seal := Color("#b8322a")
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", UiStyle.paper_panel(paper))
	# 졌을 때 힌트 한 줄("왜 졌는지", battle.gd가 DefeatHint로 고름): 창 폭에 맞춰 줄을 나누고 그 높이만큼 창을 키움
	var hint_src: String = "" if won else str(info.get("hint", ""))
	var hint_w := 800.0 - UiStyle.panel_pad() * 2.0
	var hint_text := UiStyle.wrap_words(hint_src, UiStyle.FONT, HINT_PX, hint_w) if hint_src != "" else ""
	var hint_h := UiStyle.FONT.get_multiline_string_size(hint_text, HORIZONTAL_ALIGNMENT_LEFT, -1, HINT_PX).y + HINT_GAP if hint_text != "" else 0.0
	panel.size = Vector2(800, (570 if won and not unlocked.is_empty() else 420) + star_h + hint_h)
	panel.position = (lay.viewport_size - panel.size) * 0.5
	panel.pivot_offset = panel.size * 0.5
	dim.add_child(panel)
	result_panel = panel

	# 글은 layout.json result_text. 이긴 판이 그 마당의 마지막이면 "마당을 모두", 게임의 마지막이면 "모든 마당을"
	# (2026-11-12 흐름 점검: 20판을 지켜도 결과 창이 다른 판과 똑같았음. 마당 2에서도 "해질녘 마당이 조용해졌다"로 나왔음)
	var rt: Dictionary = lay.L["result_text"]
	var kind := "lose"
	if won:
		kind = "all_done" if info.get("all_done", false) else ("yard_done" if info.get("yard_done", false) else "win")
		if info.get("challenge", false):
			kind = "challenge"   # 도전 판(2026-11-26)
	result_kind = kind
	var title := UiStyle.label(rt[kind + "_title"], 60, ink if won else Color("#8a1f18"), 0)
	title.size = Vector2(panel.size.x, 90)
	title.position = Vector2(0, 44)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var sub_text: String = str(rt[kind + "_sub"]).replace("{yard}", str(info.get("yard_name", ""))) \
		.replace("{stars}", str(int(info.get("star_total", 0)))).replace("{max}", str(int(info.get("star_max", 0))))
	var sub := UiStyle.label(sub_text, 28, Color(ink, 0.8), 0)
	sub.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	sub.size = Vector2(panel.size.x, 44)
	sub.position = Vector2(0, 132)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(sub)
	var stats := UiStyle.label(Lang.t("물리친 잡귀 %d  ·  남은 액막이 %d / %d") % [sim.spirits_defeated, sim.amakki_left, int(sim.balance["amakki"]["charges"])], 26, Color(ink, 0.65), 0)
	stats.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	stats.size = Vector2(panel.size.x, 40)
	stats.position = Vector2(0, 180)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(stats)
	if hint_text != "":
		result_hint = UiStyle.label(hint_text, HINT_PX, seal, 0)
		result_hint.size = Vector2(hint_w, hint_h - HINT_GAP)
		result_hint.position = Vector2(UiStyle.panel_pad(), 232)
		result_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(result_hint)

	# 별 3개: 조건 글자와 함께, 패널이 뜬 뒤 하나씩 톡(받은 것만 금빛)
	var star_nodes: Array[StarIcon] = []
	if star_h > 0.0:
		var conds: Array = sim.balance["stars"]
		var cw := 230.0
		var sx0 := (panel.size.x - conds.size() * cw) * 0.5
		for i in conds.size():
			var st := StarIcon.make(bool(stars[i]), 64.0)
			st.position = Vector2(sx0 + i * cw + (cw - 64.0) * 0.5, 228)
			st.scale = Vector2.ZERO
			panel.add_child(st)
			star_nodes.append(st)
			var cl := UiStyle.label(conds[i]["text"], 22, ink if stars[i] else Color(ink, 0.45), 0)
			cl.add_theme_font_override("font", UiStyle.FONT_REGULAR)
			cl.size = Vector2(cw, 32)
			cl.position = Vector2(sx0 + i * cw, 298)
			cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			panel.add_child(cl)
	if won and not unlocked.is_empty():
		var cap := UiStyle.label(Lang.t("새 수호물"), 26, seal, 0)
		cap.size = Vector2(panel.size.x, 36)
		cap.position = Vector2(0, 232 + star_h)
		cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		panel.add_child(cap)
		var w := 150.0
		var x0 := (panel.size.x - unlocked.size() * w) * 0.5
		for i in unlocked.size():
			var id: String = unlocked[i]
			var icon := UiStyle.char_icon(id, 84.0)
			icon.position = Vector2(x0 + i * w + (w - 84.0) * 0.5, 268 + star_h)
			panel.add_child(icon)
			var nm := UiStyle.label(sim.guardian_defs[id]["name"], 24, ink, 0)
			nm.size = Vector2(w, 34)
			nm.position = Vector2(x0 + i * w, 354 + star_h)
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			panel.add_child(nm)

	var primary: Button
	if won and info.get("has_next", false) and info.get("next_locked", false):
		primary = make_button(lay.L["store"]["result_button"], UiStyle.GOLD)
		primary.pressed.connect(func(): unlock_pressed.emit())
	elif won and info.get("has_next", false):
		primary = make_button(Lang.t("다음 마당"), UiStyle.GOLD)
		primary.pressed.connect(func(): next_pressed.emit())
	elif won and kind == "all_done":
		# 게임의 마지막 판: 끝맺음(마당 셋 돌아보기 + 만든 사람)이 주요 버튼
		primary = make_button(lay.L["ending"]["result_button"], UiStyle.GOLD)
		primary.pressed.connect(func(): ending_pressed.emit())
	elif won:
		primary = null
	else:
		primary = make_button(Lang.t("다시 하기"), UiStyle.GOLD)
		primary.pressed.connect(func(): retry_pressed.emit())
	# 다음 판이 없으면(마지막 판) 하나 남은 버튼이 금빛 주요 버튼
	var secondary := make_button(Lang.t("마당 고르기"), UiStyle.GOLD if won and primary == null else Color("#d9c9ad"))
	secondary.pressed.connect(func(): select_pressed.emit())
	if won and primary == null:
		secondary.size.x = GOLD_WIDE_W   # 금빛 판은 양 끝 구름 무늬 때문에 다섯 글자가 좁음(2026-11-12 화면 확인)
	var by := panel.size.y - 136
	if primary:
		primary.position = Vector2(panel.size.x * 0.5 - primary.size.x - 16, by)
		panel.add_child(primary)
		secondary.position = Vector2(panel.size.x * 0.5 + 16, by)
	else:
		secondary.position = Vector2((panel.size.x - secondary.size.x) * 0.5, by)
	panel.add_child(secondary)

	# 도장: 패널 오른쪽 위 모서리에 비스듬히. 패널이 뜬 뒤 크게 → 쾅(이기면 붉게, 지면 먹색)
	var stamp := Panel.new()
	stamp.name = "Stamp"
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sc := seal if won else ink
	stamp.add_theme_stylebox_override("panel", UiStyle.box(Color(sc, 0.1), sc, 6, 14))
	stamp.size = Vector2(150, 86)
	stamp.position = Vector2(panel.size.x - stamp.size.x + 26, -28)
	stamp.pivot_offset = stamp.size * 0.5
	stamp.rotation = -0.2
	var sl := UiStyle.label(Lang.t("지킴") if won else Lang.t("뚫림"), 44, sc, 0)
	sl.size = stamp.size
	UiStyle.fit_label(sl, 24.0)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamp.add_child(sl)
	panel.add_child(stamp)
	stamp.modulate.a = 0.0
	stamp.scale = Vector2(2.2, 2.2)

	# 패배는 뚫린 줄을 먼저 보여 주고(0.6초) 패널을 띄운다. 승리는 짧은 여운 뒤.
	panel.modulate.a = 0.0
	panel.scale = Vector2(0.85, 0.85)
	var t := create_tween()
	# 반복 플레이에서 지루하지 않게: 연출 도중 아무 데나 탭하면 바로 끝난 상태로
	dim.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and t.is_valid() and t.is_running():
			t.custom_step(10.0)
			skip_requested.emit())
	t.tween_interval(0.6 if not won else 0.4)
	t.tween_property(dim, "color:a", 0.45, 0.25)
	t.parallel().tween_property(panel, "modulate:a", 1.0, 0.25)
	t.parallel().tween_property(panel, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(stamp, "modulate:a", 1.0, 0.06)
	t.parallel().tween_property(stamp, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(panel, "position:y", panel.position.y + 6.0, 0.05)   # 도장 찍는 순간 패널이 살짝 눌림
	t.tween_property(panel, "position:y", panel.position.y, 0.1)
	for st in star_nodes:   # 도장 뒤 별이 하나씩 톡(받은 별은 방울 소리)
		t.tween_property(st, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if st.earned:
			t.parallel().tween_callback(Audio.play_sfx.bind("collect"))
	result_stars = star_nodes


## 잠깐 멈춤 메뉴. 게임이 멈춘(tree.paused) 동안에도 눌리도록 WHEN_PAUSED.
func show_pause_menu() -> void:
	if pause_menu:
		return
	hide_info()
	var dim := ColorRect.new()
	dim.process_mode = Node.PROCESS_MODE_WHEN_PAUSED
	dim.z_index = MENU_Z   # 튜토리얼 말풍선 등 나중에 붙은 UI보다 위에(2026-11-08 말풍선이 메뉴를 가렸음)
	dim.color = Color(0, 0, 0, 0.5)
	dim.size = lay.viewport_size
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(dim)
	pause_menu = dim
	var items := [
		[Lang.t("계속하기"), UiStyle.GOLD, resume_pressed],
		[Lang.t("다시 하기"), PAUSE_SECONDARY, retry_pressed],
		[Lang.t("마당 고르기"), PAUSE_SECONDARY, select_pressed],
		[Lang.t("처음 화면"), PAUSE_SECONDARY, main_pressed],
		[Lang.t("도움말"), PAUSE_SECONDARY, help_pressed],
		[Lang.t("설정"), PAUSE_SECONDARY, settings_pressed],
	]
	var bw := 380.0
	var bh := 88.0
	var gap := 20.0
	var panel := Panel.new()
	# 한지 창(결과·설정과 같은 바탕, 2026-11-10 "남은 곳도 하나씩 맞춰줘" ②). 그림이 없으면 예전 어두운 상자.
	var paper := UiStyle.skin_box("panel_skin")
	panel.add_theme_stylebox_override("panel", paper if paper else UiStyle.box(Color("#2b1d17"), UiStyle.GOLD, 6, 24))
	panel.size = Vector2(bw + 120.0, 140.0 + items.size() * (bh + gap) + 40.0)
	panel.position = (lay.viewport_size - panel.size) * 0.5
	dim.add_child(panel)
	pause_panel = panel
	# 한지 위에서는 먹색 글자(테두리 없음), 어두운 상자 위에서는 금빛
	var title := UiStyle.label(Lang.t("잠깐 멈춤"), 52, PAUSE_INK if paper else UiStyle.GOLD, 0 if paper else 6)
	title.size = Vector2(panel.size.x, 80)
	title.position = Vector2(0, 36)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(title)
	var y := 140.0
	for it in items:
		var b := make_button(it[0], it[1])
		b.size = Vector2(bw, bh)
		b.position = Vector2((panel.size.x - bw) * 0.5, y)
		var sig: Signal = it[2]
		b.pressed.connect(func():
			Audio.play_sfx("ui_tap")
			sig.emit())
		panel.add_child(b)
		y += bh + gap


## 설정 창(잠깐 멈춤 메뉴 위에). 멈춘 채로 열리고 닫힌다.
## 도움말 창(잠깐 멈춤 메뉴 위에). 멈춘 채로 열리고 닫힌다.
func show_help() -> HelpPanel:
	var p := HelpPanel.new()
	add_child(p)
	return p


func show_settings() -> SettingsPanel:
	var p := SettingsPanel.new()
	add_child(p)
	return p


func hide_pause_menu() -> void:
	if pause_menu:
		pause_menu.queue_free()
		pause_menu = null


static func make_button(text: String, color: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.size = Vector2(300, 96)
	b.add_theme_font_override("font", UiStyle.FONT_TITLE)   # 버튼 글자는 붓 명조(2026-11-10)
	b.add_theme_font_size_override("font_size", 36)
	b.add_theme_color_override("font_color", Color("#2b1d17"))
	b.add_theme_color_override("font_pressed_color", Color("#2b1d17"))
	b.add_theme_color_override("font_hover_color", Color("#2b1d17"))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	style_button(b, color)
	# 글이 버튼(금빛이면 구름 끝 안쪽)보다 길면 글자를 줄임 — 크기를 정한 뒤·화면에 붙을 때 맞춤
	b.resized.connect(fit_button_text.bind(b))
	b.ready.connect(fit_button_text.bind(b))
	return b


## 버튼 글이 바탕 안(금빛은 양 끝 구름 안쪽)에 들어가게 글자 크기를 줄임. 누가 글자 크기를 바꿨으면 그 크기에서 다시 잼.
static func fit_button_text(b: Button) -> void:
	if not is_instance_valid(b) or b.text == "" or b.size.x <= 0.0:
		return
	var cur := b.get_theme_font_size("font_size")
	if not b.has_meta("fit_last_px") or int(b.get_meta("fit_last_px")) != cur:
		b.set_meta("fit_base_px", cur)
	var sb := b.get_theme_stylebox("normal")
	var side := 18.0
	if sb is StyleBoxTexture:
		side = maxf(side, sb.texture_margin_left)
	var px := UiStyle.fit_px(b.text, b.get_theme_font("font"), int(b.get_meta("fit_base_px")), b.size.x - side * 2.0, 18)
	b.add_theme_font_size_override("font_size", px)
	b.set_meta("fit_last_px", px)


## 버튼 바탕만 입힘(금빛이면 구름 판 그림, 아니면 단색 상자). 탭처럼 고른 상태에 따라 바탕을 바꿀 때도 씀.
static func style_button(b: Button, color: Color) -> void:
	var skin := UiStyle.skin_box("button_skin") if color == UiStyle.GOLD else null
	if skin:
		# 금빛 주요 버튼은 구름 무늬 옻칠 판 그림(2026-11-10 사용자: "B 하나씩 진행하자" ③). 눌림·올림은 밝기만.
		var st: Dictionary = DataDB.layout["button_skin"]
		skin.set_content_margin_all(float(st["content_margin_px"]))
		b.add_theme_stylebox_override("normal", skin)
		for state in ["hover", "pressed"]:
			var s2: StyleBoxTexture = skin.duplicate()
			var k := float(st[state + "_brightness"])
			s2.modulate_color = Color(k, k, k)
			b.add_theme_stylebox_override(state, s2)
		fit_button_text(b)   # 탭처럼 바탕이 바뀌면(구름 끝) 다시 맞춤
		return
	b.add_theme_stylebox_override("normal", UiStyle.box(color, color.darkened(0.4), 4, 18))
	b.add_theme_stylebox_override("hover", UiStyle.box(color.lightened(0.1), color.darkened(0.4), 4, 18))
	b.add_theme_stylebox_override("pressed", UiStyle.box(color.darkened(0.15), color.darkened(0.5), 4, 18))
	fit_button_text(b)
