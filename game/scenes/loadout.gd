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
var go_button: Button


func _ready() -> void:
	var vp := get_viewport_rect().size
	stage_id = GameState.current_stage_id if GameState.current_stage_id != "" else DataDB.stage_order[0]
	stage = DataDB.get_stage(stage_id)
	max_n = int(DataDB.balance["loadout_max"])
	chosen = DataLoader.recommend_loadout(stage, DataDB.guardians, DataDB.spirits, max_n)
	_build_background(vp)
	var left := 80.0 + UiStyle.safe_left_px(vp)
	var title := UiStyle.label("출진 준비 — " + str(stage.get("name", stage_id)), 54, Color("#fff1d0"), 12)
	title.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	title.position = Vector2(left, 48)
	add_child(title)

	# 나오는 잡귀
	var cap := UiStyle.label("나오는 잡귀", 30, Color("#fff1d0"), 8)
	cap.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	cap.position = Vector2(left, 150)
	add_child(cap)
	var seen: Array = []
	for ev in stage.get("spawns", []):
		if not seen.has(ev["spirit"]):
			seen.append(ev["spirit"])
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
	count_label = UiStyle.label("", 34, Color("#fff1d0"), 8)
	count_label.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	count_label.position = Vector2(left, vp.y - 130)
	add_child(count_label)

	var back := Hud.make_button("마당 고르기", Color("#e8dccb"))
	back.position = Vector2(vp.x - back.size.x * 2 - 120, vp.y - back.size.y - 50)
	back.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		SceneFader.go_to("res://scenes/stage_select.tscn"))
	add_child(back)
	go_button = Hud.make_button("출진", UiStyle.GOLD)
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
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(nm)
	var cost := UiStyle.label("부적 %d" % int(def["cost"]), 22, UiStyle.GOLD if framed else Color(INK, 0.7), 4 if framed else 0)
	cost.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	cost.size = Vector2(TILE.x, 30)
	cost.position = Vector2(0, 182)
	cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(cost)
	if framed:
		var sel := Panel.new()   # 맨 위(그림·글자 위)에 금빛 테두리
		sel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sel.add_theme_stylebox_override("panel", UiStyle.box(Color.TRANSPARENT, UiStyle.GOLD, 6, 14))
		sel.size = TILE
		b.add_child(sel)
		sels[id] = sel
	b.pressed.connect(func(): toggle(id))
	return b


## 카드 넣고 빼기. 꽉 찼으면 못 넣음(소리로 알림). 하나도 없이는 못 나감.
func toggle(id: String) -> void:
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
	count_label.text = "들고 갈 수호물 %d / %d" % [chosen.size(), max_n]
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
