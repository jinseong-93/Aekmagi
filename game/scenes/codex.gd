extends Control
## 요괴 도감(로드맵 2d, 2026-11-09 사용자: "메인에 올리고 2d 진행해줘").
## 왼쪽: 수호물·잡귀 그림 칸(만난 것만 그림과 이름, 못 만난 것은 검은 그림자 + ???), 오른쪽: 고른 것의 그림·수치·설명·옛이야기.
## 만남: 수호물은 그 카드가 열린 마당에 들어갈 수 있으면, 잡귀는 판에서 한 번이라도 나왔으면(SaveManager).
## 글(설명·옛이야기)은 data의 desc·lore — 화면은 그리기만.

const PAPER := Color("#f1e2bf")
const INK := Color("#3a2418")
const SEAL := Color("#b8322a")
const TILE := Vector2(110, 128)   # 마당 3(2026-11-26)으로 수호물 11·잡귀 13 → 7칸씩 두 줄(전엔 126×148 6칸 — 잡귀 셋째 줄이 화면 밖)
const TILE_GAP := 10.0
const ICON_PX := 76.0
const NAME_MIN_PX := 15   # 칸 이름을 이보다 작게 줄여야 하면 두 줄로
const PER_ROW := 7

var tiles := {}          # id → Button
var selected := ""
var detail: Panel
var _detail_box: Control


func _ready() -> void:
	var vp := get_viewport_rect().size
	_build_background(vp)
	var left := 80.0 + UiStyle.safe_left_px(vp)
	var title := UiStyle.label(Lang.t("요괴 도감"), 64, Color("#fff1d0"), 12)
	title.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	title.position = Vector2(left, 50)
	add_child(title)
	var back := Hud.make_button(Lang.t("처음으로"), Color("#e8dccb"))
	back.size = Vector2(240, 84)
	back.position = Vector2(vp.x - back.size.x - 80, 56)
	back.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		SceneFader.go_to("res://scenes/main_menu.tscn"))
	add_child(back)

	var y := 190.0
	var first := ""
	for section in [[Lang.t("수호물"), "guardian", DataDB.guardians], [Lang.t("잡귀"), "spirit", DataDB.spirits]]:
		var cap := UiStyle.label(section[0], 34, Color("#fff1d0"), 8)
		cap.add_theme_color_override("font_outline_color", Color("#3a1a10"))
		cap.position = Vector2(left, y)
		add_child(cap)
		y += 56.0
		var i := 0
		for id in section[2]:
			var t := _make_tile(id, section[1] == "spirit")
			t.position = Vector2(left + (i % PER_ROW) * (TILE.x + TILE_GAP), y + (i / PER_ROW) * (TILE.y + TILE_GAP))
			add_child(t)
			tiles[id] = t
			if first == "" and is_met(id):
				first = id
			i += 1
		var lines := int(ceil(float(i) / PER_ROW))
		y += lines * (TILE.y + TILE_GAP) + 28.0
	var dx := left + PER_ROW * (TILE.x + TILE_GAP) + 28.0
	detail = Panel.new()
	detail.add_theme_stylebox_override("panel", UiStyle.paper_panel(PAPER))
	detail.position = Vector2(dx, 190)
	detail.size = Vector2(vp.x - dx - 80.0, vp.y - 190 - 60)
	add_child(detail)
	select(first if first != "" else DataDB.guardians.keys()[0])


func is_met(id: String) -> bool:
	if DataDB.guardians.has(id):
		return SaveManager.has_met_guardian(id, DataDB.guardians, DataDB.stage_order)
	return SaveManager.has_met_spirit(id)


func _make_tile(id: String, is_spirit: bool) -> Button:
	var met := is_met(id)
	var b := Button.new()
	b.size = TILE
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	var icon := UiStyle.char_icon(id, ICON_PX)
	icon.position = Vector2((TILE.x - ICON_PX) * 0.5, 10)
	if not met:
		icon.modulate = Color(0, 0, 0, 0.55)   # 못 만난 것: 검은 그림자
	b.add_child(icon)
	var def: Dictionary = DataDB.spirits[id] if is_spirit else DataDB.guardians[id]
	var nm := UiStyle.label(def["name"] if met else "???", 18, INK if met else Color(INK, 0.5), 0)
	nm.size = Vector2(TILE.x, 30)
	nm.position = Vector2(0, TILE.y - 36)
	UiStyle.fit_label(nm, 8.0, NAME_MIN_PX)
	if nm.get_theme_font_size("font_size") <= NAME_MIN_PX and nm.text.contains(" "):
		# 영어 두 낱말 이름(Talisman Pole 등)은 너무 작아지지 않게 두 줄로(2026-12-08 영어 지원)
		nm.text = nm.text.replace(" ", "\n")
		nm.add_theme_font_size_override("font_size", 18)
		nm.add_theme_constant_override("line_spacing", -6)
		nm.size = Vector2(TILE.x, 44)
		nm.position = Vector2(0, TILE.y - 46)
		UiStyle.fit_label(nm, 8.0, 14)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nm.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_child(nm)
	b.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		select(id))
	return b


func _style_tile(id: String) -> void:
	var on := id == selected
	var met := is_met(id)
	var paper := PAPER if met else Color(0.85, 0.78, 0.66)
	var border := UiStyle.GOLD if on else Color("#8a6a4a")
	var w := 6 if on else 3
	var b: Button = tiles[id]
	for st in ["normal", "hover", "pressed"]:
		var c := paper.lightened(0.06) if st == "hover" else (paper.darkened(0.08) if st == "pressed" else paper)
		b.add_theme_stylebox_override(st, UiStyle.box(c, border, w, 16))


func select(id: String) -> void:
	selected = id
	for k in tiles:
		_style_tile(k)
	_show_detail(id)


func _show_detail(id: String) -> void:
	if _detail_box:
		_detail_box.queue_free()
	_detail_box = Control.new()
	_detail_box.size = detail.size
	_detail_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	detail.add_child(_detail_box)
	var is_spirit := DataDB.spirits.has(id)
	var def: Dictionary = DataDB.spirits[id] if is_spirit else DataDB.guardians[id]
	var met := is_met(id)
	var pad := UiStyle.panel_pad()
	var w := detail.size.x - pad * 2
	var big := UiStyle.char_icon(id, 200.0)
	big.position = Vector2(pad, pad)
	if not met:
		big.modulate = Color(0, 0, 0, 0.55)
	_detail_box.add_child(big)
	var tx := pad + 230.0
	var tag := UiStyle.label(Lang.t("잡귀", "tag") if is_spirit else Lang.t("수호물", "tag"), 26, SEAL if is_spirit else Color("#8a5a10"), 0)
	tag.position = Vector2(tx, pad + 10)
	_detail_box.add_child(tag)
	var nm := UiStyle.label(def["name"] if met else "???", 52, INK, 0)
	nm.position = Vector2(tx, pad + 44)
	_detail_box.add_child(nm)
	var y := pad + 230.0
	if not met:
		var where := int(def["first_stage"]) if is_spirit else int(def["unlock_stage"])
		var hint := UiStyle.label(Lang.t("아직 만나지 못했어요. %d번째 마당에서 만나요.") % where, 28, Color(INK, 0.7), 0)
		hint.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		hint.position = Vector2(pad, y)
		_detail_box.add_child(hint)
		return
	var speed := float(DataDB.balance["game_speed"])
	# 두 줄: 비용·체력 / 공격 수치(한 줄에 몰면 청사초롱처럼 길 때 "· 체력"이 다음 줄 맨 앞에 매달림 — 2026-11-09 화면 확인)
	var base := (Lang.t("부적 %d · ") % int(def["cost"]) if not is_spirit else "") + Lang.t("체력 %d") % int(def["hp"])
	var sy := pad + 116.0
	for line_text in [base, Hud.stat_line(def, is_spirit, speed)]:
		var st := UiStyle.label(line_text, 24, Color(INK, 0.75), 0)
		st.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		st.position = Vector2(tx, sy)
		_detail_box.add_child(st)
		sy += 36.0
	y = _paragraph(def["desc"], 28, INK, pad, y, w)
	y += 24.0
	var line := ColorRect.new()
	line.color = Color(INK, 0.2)
	line.position = Vector2(pad, y)
	line.size = Vector2(w, 2)
	_detail_box.add_child(line)
	y += 22.0
	var lh := UiStyle.label(Lang.t("옛이야기"), 28, SEAL, 0)
	lh.position = Vector2(pad, y)
	_detail_box.add_child(lh)
	y += 48.0
	y = _paragraph(def["lore"], 26, Color(INK, 0.9), pad, y, w)
	content_bottom = y


var content_bottom := 0.0   # 테스트용: 글이 끝나는 높이(창 안에 들어가는지)


func _paragraph(text: String, px: int, color: Color, x: float, y: float, w: float) -> float:
	var t := UiStyle.wrap_words(text, UiStyle.FONT_REGULAR, px, w)
	var l := UiStyle.label(t, px, color, 0)
	l.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	l.position = Vector2(x, y)
	_detail_box.add_child(l)
	return y + UiStyle.FONT_REGULAR.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).y


func _build_background(vp: Vector2) -> void:
	var base := ColorRect.new()
	base.color = Color("#2b1d17")
	base.size = vp
	add_child(base)
	if ResourceLoader.exists(BattleView.BG_PATH):
		var bg := TextureRect.new()
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bg.texture = load(BattleView.BG_PATH)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		var sc: Dictionary = DataDB.layout["scene"]
		var r := BattleView.bg_rect(bg.texture.get_size(), vp, vp.x, float(sc["bg_gate_center_frac"]), float(sc["bg_usable_width_frac"]))
		bg.position = r.position
		bg.size = r.size
		add_child(bg)
	var dim := ColorRect.new()
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.color = Color(0.08, 0.05, 0.04, 0.62)
	dim.size = vp
	add_child(dim)
