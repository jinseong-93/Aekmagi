extends Control
## 출진 준비(로드맵 3 — 마당 2, 2026-11-09): 카드가 loadout_max장보다 많은 판에서 들고 갈 카드를 고른다.
## 처음엔 추천 카드가 골라져 있음(봇도 같은 규칙 — DataLoader.recommend_loadout). 위에는 이 판에 나오는 잡귀.
## 카드를 누르면 넣고 빼기(꽉 차면 더 못 넣음). "출진"으로 판에 들어감.

const PAPER := Color("#f1e2bf")
const INK := Color("#3a2418")
const SEAL := Color("#b8322a")
const TILE := Vector2(190, 230)
const GAP := 22.0

var stage_id := ""
var stage: Dictionary
var max_n := 6
var chosen: Array = []
var tiles := {}
var fills := {}   # id → 나무 틀 안 진한 바탕(틀 그림이 있을 때만)
var sels := {}    # id → 고른 카드의 금빛 테두리(틀 그림이 있을 때만)
const FILL_ON := Color("#3a2a20")    # 카드바 카드(card_view.gd)와 같은 바탕
const FILL_OFF := Color("#2a221d")
var count_label: Label
var hint_label: Label
## 아래쪽 설명 창(2026-11-11 사용자: "마당 고르기랑 출진 준비 아래쪽 채우기"): 마지막에 누른 카드의 수치·설명과
## 이 판에 나오는 잡귀 가운데 그 카드가 잘 듣는 잡귀. 전투의 카드 정보 창과 같은 어두운 상자·같은 글.
var info_panel: Panel
var info_id := ""
var stage_spirits: Array = []   # 이 판에 나오는 잡귀(처음 나오는 순서)
const INFO_H := 166.0
const INFO_ICON := 104.0
const INFO_PAD := 20.0
const COUNTER_ICON := 56.0
const BADGE_ICON := 34.0        # 카드 오른쪽 위: 이 판에서 이 카드가 잘 듣는 잡귀
var go_button: Button


func _ready() -> void:
	var vp := get_viewport_rect().size
	stage_id = GameState.current_stage_id if GameState.current_stage_id != "" else DataDB.stage_order[0]
	stage = DataDB.get_stage(stage_id)
	max_n = int(DataDB.balance["loadout_max"])
	chosen = DataLoader.recommend_loadout(stage, DataDB.guardians, DataDB.spirits, max_n)
	_build_background(vp)
	var left := 80.0 + UiStyle.safe_left_px(vp)
	var title := UiStyle.label(Lang.t("출진 준비 — %s") % str(stage.get("name", stage_id)), 54, Color("#fff1d0"), 12)
	title.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	title.position = Vector2(left, 48)
	add_child(title)

	# 나오는 잡귀
	var cap := UiStyle.label(Lang.t("나오는 잡귀"), 30, Color("#fff1d0"), 8)
	cap.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	cap.position = Vector2(left, 150)
	add_child(cap)
	var seen: Array = []
	for ev in stage.get("spawns", []):
		if not seen.has(ev["spirit"]):
			seen.append(ev["spirit"])
	stage_spirits = seen
	for i in seen.size():
		var ic := UiStyle.char_icon(seen[i], 84.0)
		ic.position = Vector2(left + 190 + i * 96, 128)
		add_child(ic)

	# 카드
	var cards: Array = stage["cards"]
	var per_row := 6
	var total_w := per_row * TILE.x + (per_row - 1) * GAP
	var x0 := maxf(left, (vp.x - total_w) * 0.5)
	for i in cards.size():
		var id: String = cards[i]
		var t := _make_tile(id)
		t.position = Vector2(x0 + (i % per_row) * (TILE.x + GAP), 250 + (i / per_row) * (TILE.y + GAP))
		add_child(t)
		tiles[id] = t
	var rows := ceili(cards.size() / float(per_row))
	info_panel = Panel.new()
	info_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_panel.add_theme_stylebox_override("panel", UiStyle.box(Color(0.12, 0.08, 0.06, 0.92), UiStyle.GOLD, 3, 14))
	info_panel.size = Vector2(total_w, INFO_H)
	info_panel.position = Vector2(x0, 250 + rows * (TILE.y + GAP) + 4.0)
	add_child(info_panel)
	# 처음엔 이 판 잡귀를 푸는 카드(있으면)의 설명부터
	var first: String = cards[0]
	for id in cards:
		if not counters_in_stage(id).is_empty():
			first = id
			break
	show_info(first)
	count_label = UiStyle.label("", 34, Color("#fff1d0"), 8)
	count_label.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	count_label.position = Vector2(left, vp.y - 130)
	add_child(count_label)
	# 설명만 보는 법 안내(터치는 길게 누르기, PC는 마우스 올리기)
	var cfg: Dictionary = DataDB.layout["loadout"]
	hint_label = UiStyle.label(cfg["hint_touch"] if OS.has_feature("mobile") else cfg["hint_mouse"], 24, Color(1.0, 0.95, 0.82, 0.75), 6)
	hint_label.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	hint_label.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	hint_label.position = Vector2(left, vp.y - 78)
	add_child(hint_label)

	var back := Hud.make_button(Lang.t("마당 고르기"), Color("#e8dccb"))
	back.position = Vector2(vp.x - back.size.x * 2 - 120, vp.y - back.size.y - 50)
	back.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		SceneFader.go_to("res://scenes/stage_select.tscn"))
	add_child(back)
	go_button = Hud.make_button(Lang.t("출진"), UiStyle.GOLD)
	go_button.position = Vector2(vp.x - go_button.size.x - 80, vp.y - go_button.size.y - 50)
	go_button.pressed.connect(start)
	add_child(go_button)
	_refresh()


func _make_tile(id: String) -> Button:
	var def: Dictionary = DataDB.guardians[id]
	var b := Button.new()
	b.size = TILE
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# 카드바 카드와 같은 나무 틀 + 진한 바탕(2026-11-10 "남은 곳도 하나씩 맞춰줘" ③). 틀 그림이 없으면 예전 한지색 상자.
	var fill := UiStyle.add_wood_frame(b, FILL_ON)
	var framed := fill != null
	if framed:
		fills[id] = fill
	var ic := UiStyle.char_icon(id, 120.0)
	ic.position = Vector2((TILE.x - 120.0) * 0.5, 14)
	b.add_child(ic)
	var nm := UiStyle.label(def["name"], 26, UiStyle.TEXT if framed else INK, 4 if framed else 0)
	nm.size = Vector2(TILE.x, 36)
	nm.position = Vector2(0, 142)
	UiStyle.fit_label(nm, 20.0)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(nm)
	var cost := UiStyle.label(Lang.t("부적 %d") % int(def["cost"]), 22, UiStyle.GOLD if framed else Color(INK, 0.7), 4 if framed else 0)
	cost.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	cost.size = Vector2(TILE.x, 30)
	cost.position = Vector2(0, 182)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(cost)
	# 이 판에서 이 카드가 잘 듣는 잡귀를 오른쪽 위에 작게(고를 때 한눈에)
	var hits := counters_in_stage(id)
	for i in hits.size():
		var badge := UiStyle.char_icon(hits[i], BADGE_ICON)
		badge.position = Vector2(TILE.x - 18.0 - BADGE_ICON, 16 + i * (BADGE_ICON - 2.0))   # 세로로 쌓음(옆으로 놓으면 그림 얼굴을 가림)
		b.add_child(badge)
	if framed:
		var sel := Panel.new()   # 맨 위(그림·글자 위)에 금빛 테두리
		sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel.add_theme_stylebox_override("panel", UiStyle.box(Color.TRANSPARENT, UiStyle.GOLD, 6, 14))
		sel.size = TILE
		b.add_child(sel)
		sels[id] = sel
	# 짧게 누르면 넣고 빼기, 길게 누르면(또는 마우스를 올리면) 설명만 — 고른 카드는 그대로
	# (2026-11-11 사용자: "출진 준비에서 설명 보기와 선택 나누기 이거 진행하자")
	b.button_down.connect(func(): _on_tile_down(id))
	b.button_up.connect(func(): _on_tile_up.call_deferred(id))   # pressed보다 먼저 와도 길게 누른 표시가 남아 있게
	b.pressed.connect(func(): _on_tile_pressed(id))
	b.mouse_entered.connect(func(): show_info(id))
	return b


var _down_id := ""       # 지금 누르고 있는 카드
var _down_serial := 0    # 누를 때마다 늘어남(늦게 끝난 타이머가 다른 누름을 건드리지 않게)
var _long_id := ""       # 길게 눌러 설명만 본 카드(손을 뗄 때 넣고 빼기를 하지 않음)


func _on_tile_down(id: String) -> void:
	_down_id = id
	_long_id = ""
	_down_serial += 1
	var serial := _down_serial
	await get_tree().create_timer(float(DataDB.layout["loadout"]["longpress_sec"])).timeout
	if is_inside_tree() and serial == _down_serial and _down_id == id:
		_long_id = id
		show_info(id)


func _on_tile_up(id: String) -> void:
	if _down_id == id:
		_down_id = ""
	_long_id = ""


func _on_tile_pressed(id: String) -> void:
	if _long_id == id:
		return   # 길게 눌러 설명만 봄
	toggle(id)


## 이 판에 나오는 잡귀 가운데 이 카드가 잘 듣는 것(spirits.countered_by).
func counters_in_stage(card_id: String) -> Array:
	var out: Array = []
	for sid in stage_spirits:
		if DataDB.spirits[sid].get("countered_by", []).has(card_id):
			out.append(sid)
	return out


## 설명 창을 이 카드로 바꿈.
func show_info(id: String) -> void:
	info_id = id
	for c in info_panel.get_children():
		info_panel.remove_child(c)
		c.free()   # 바로 지움(queue_free는 프레임 끝까지 떠도는 노드가 됨 — 창의 글·그림뿐이라 안전)
	var def: Dictionary = DataDB.guardians[id]
	var speed := float(DataDB.balance["game_speed"])
	var icon := UiStyle.char_icon(id, INFO_ICON)
	icon.position = Vector2(INFO_PAD, (INFO_H - INFO_ICON) * 0.5)
	info_panel.add_child(icon)
	var hits := counters_in_stage(id)
	var right_w := 0.0 if hits.is_empty() else maxf(236.0, hits.size() * (COUNTER_ICON + 8.0)) + INFO_PAD
	var tx := INFO_PAD * 2.0 + INFO_ICON
	var tw := info_panel.size.x - tx - INFO_PAD - right_w
	var name := UiStyle.label(def["name"], 32, UiStyle.GOLD, 0)
	name.position = Vector2(tx, 8)
	info_panel.add_child(name)
	var line := UiStyle.label(Hud.card_line(def, speed), 22, UiStyle.TEXT_DIM, 0)
	line.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	line.position = Vector2(tx + name.get_minimum_size().x + 20.0, 18)
	info_panel.add_child(line)
	var stat := UiStyle.label(UiStyle.wrap_words(Hud.stat_line(def, false, speed), UiStyle.FONT_REGULAR, 22, tw), 22, Color("#ffcf8a"), 0)
	stat.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	stat.position = Vector2(tx, 52)
	info_panel.add_child(stat)
	var desc := UiStyle.label(UiStyle.wrap_words(def["desc"], UiStyle.FONT_REGULAR, 22, tw), 22, UiStyle.TEXT, 0)
	desc.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	desc.position = Vector2(tx, 52 + stat.get_minimum_size().y)
	info_panel.add_child(desc)
	if not hits.is_empty():
		var rx := info_panel.size.x - right_w
		var cap := UiStyle.label(Lang.t("이 판에서 잘 듣는 잡귀"), 22, UiStyle.GOLD, 0)
		cap.position = Vector2(rx, 16)
		info_panel.add_child(cap)
		for i in hits.size():
			var ic := UiStyle.char_icon(hits[i], COUNTER_ICON)
			ic.position = Vector2(rx + i * (COUNTER_ICON + 8.0), 52)
			info_panel.add_child(ic)
			var nm := UiStyle.label(DataDB.spirits[hits[i]]["name"], 20, UiStyle.TEXT, 0)
			nm.add_theme_font_override("font", UiStyle.FONT_REGULAR)
			nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			nm.size = Vector2(COUNTER_ICON + 8.0, 26)
			nm.position = Vector2(rx + i * (COUNTER_ICON + 8.0) - 4.0, 52 + COUNTER_ICON + 2.0)
			info_panel.add_child(nm)


## 카드 넣고 빼기. 꽉 찼으면 못 넣음(소리로 알림). 하나도 없이는 못 나감. 누른 카드의 설명이 아래 창에 나옴.
func toggle(id: String) -> void:
	show_info(id)
	if chosen.has(id):
		chosen.erase(id)
		Audio.play_sfx("ui_tap")
	elif chosen.size() < max_n:
		chosen.append(id)
		Audio.play_sfx("ui_tap")
	else:
		Audio.play_sfx("reject")
	_refresh()


func _refresh() -> void:
	for id in tiles:
		var on := chosen.has(id)
		var b: Button = tiles[id]
		b.modulate = Color.WHITE if on else Color(0.8, 0.8, 0.8)
		if sels.has(id):
			sels[id].visible = on
			UiStyle.set_wood_fill(fills[id], FILL_ON if on else FILL_OFF)
			continue
		var paper := PAPER if on else Color(0.55, 0.5, 0.45)
		var border := UiStyle.GOLD if on else Color("#5a4636")
		for st in ["normal", "hover", "pressed"]:
			var c := paper.lightened(0.06) if st == "hover" else (paper.darkened(0.08) if st == "pressed" else paper)
			b.add_theme_stylebox_override(st, UiStyle.box(c, border, 7 if on else 3, 18))
	count_label.text = Lang.t("들고 갈 수호물 %d / %d") % [chosen.size(), max_n]
	go_button.disabled = chosen.is_empty()


func start() -> void:
	if SceneFader.busy or chosen.is_empty():
		return
	Audio.play_sfx("ui_tap")
	# 열린 순서 그대로(카드바 순서가 매번 같게)
	var ordered: Array = stage["cards"].filter(func(c): return chosen.has(c))
	GameState.start_stage(stage_id, PackedStringArray(ordered))
	SceneFader.go_to("res://scenes/battle.tscn")


func _build_background(vp: Vector2) -> void:
	var base := ColorRect.new()
	base.color = Color("#2b1d17")
	base.size = vp
	add_child(base)
	var cfg := BattleView.yard_of(stage, DataDB.layout)
	var path := BattleView.yard_bg_path(cfg)
	if ResourceLoader.exists(path):
		var bg := TextureRect.new()
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.texture = load(path)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		var r := BattleView.bg_rect(bg.texture.get_size(), vp, vp.x, float(cfg["gate_frac"]), float(cfg["usable_frac"]))
		bg.position = r.position
		bg.size = r.size
		add_child(bg)
	var dim := ColorRect.new()
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.color = Color(0.08, 0.05, 0.04, 0.6)
	dim.size = vp
	add_child(dim)
