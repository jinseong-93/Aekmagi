extends Control
## 첫 화면: 민속촌 마당 배경 + 제목 + 수호물(왼쪽)·잡귀(오른쪽)가 마주 선 모습 + 시작 버튼.
## 2026-11-08 "(가칭) 그레이박스" 상태였던 것을 M4 메뉴 다듬기로 바꿈. 문구·등장 캐릭터는 layout.json "main_menu".

var start_button: Button
var settings_button: Button
var codex_button: Button
var help_button: Button
var credits_button: Button
var title: Control   # 로고 그림(assets/ui/title_logo.png)이 있으면 그림, 없으면 글자
const LOGO_PATH := "res://assets/ui/title_logo.png"
const INTRO_STAGGER_SEC := 0.54   # 캐릭터들이 차례로 나오는 데 걸리는 전체 시간(예전 9명 × 0.06초)
var units: Array[UnitView] = []
var bg: TextureRect


func _ready() -> void:
	var cfg: Dictionary = DataDB.layout["main_menu"]
	var vp := get_viewport_rect().size   # 처음 _ready 때는 Control 크기가 아직 0일 수 있음
	_build_background(cfg, vp)

	var ground_y := vp.y * 0.86
	var px := float(cfg["unit_px"])
	var anim: Dictionary = DataDB.layout["anim"]
	var stage := Node2D.new()
	add_child(stage)
	# 뒷줄: 마당 2 캐릭터(2026-11-21 사용자: "첫 화면에 마당 2 캐릭터도 넣어줘"). 앞줄 사이사이에 조금 작고 높게 서서
	# 앞줄 뒤에 그려진다(먼저 붙임). 자리는 앞줄 간격의 반 칸씩 어긋나게.
	# 맨 뒷줄: 마당 3 캐릭터(2026-11-26). 뒷줄보다 더 작고 높게, 가장 먼저 붙여 맨 뒤에 그려짐. 자리는 앞줄 칸 사이
	var far_px := px * float(cfg["far_row_scale"])
	var far_y := ground_y - float(cfg["far_row_raise_px"])
	var gf: Array = cfg["guardians_far"]
	for i in gf.size():
		var id: String = gf[i]
		var x := UiStyle.safe_left_px(vp) + vp.x * (0.06 + 0.075 * (i + 1))
		var u := _unit(stage, id, DataDB.guardians[id]["name"], false, far_px, Vector2(x, far_y), anim)
		u.scale = Vector2.ONE * float(DataDB.layout["guardian_display_scale"].get(id, 1.0))
		units.append(u)
	var sf: Array = cfg["spirits_far"]
	for i in sf.size():
		var id: String = sf[i]
		var x := vp.x * (0.94 - 0.085 * (i + 1))
		var u := _unit(stage, id, DataDB.spirits[id]["name"], true, far_px, Vector2(x, far_y), anim)
		u.scale = Vector2.ONE * float(DataDB.layout["spirit_display_scale"].get(id, 1.0))
		units.append(u)
	var back_px := px * float(cfg["back_row_scale"])
	var back_y := ground_y - float(cfg["back_row_raise_px"])
	var gb: Array = cfg["guardians_back"]
	for i in gb.size():
		var id: String = gb[i]
		var x := UiStyle.safe_left_px(vp) + vp.x * (0.06 + 0.075 * (i + 0.5))
		units.append(_unit(stage, id, DataDB.guardians[id]["name"], false, back_px, Vector2(x, back_y), anim))
	var sb: Array = cfg["spirits_back"]
	for i in sb.size():
		var id: String = sb[i]
		var x := vp.x * (0.94 - 0.085 * (i + 0.5))
		var u := _unit(stage, id, DataDB.spirits[id]["name"], true, back_px, Vector2(x, back_y), anim)
		u.scale = Vector2.ONE * float(DataDB.layout["spirit_display_scale"].get(id, 1.0))
		units.append(u)
	# 수호물: 왼쪽에서 오른쪽을 보며 한 줄로(앞줄이 조금 아래), 잡귀: 오른쪽에서 왼쪽을 보며
	var g_ids: Array = cfg["guardians"]
	for i in g_ids.size():
		var id: String = g_ids[i]
		var x := UiStyle.safe_left_px(vp) + vp.x * (0.06 + 0.075 * i)   # 노치 피함
		units.append(_unit(stage, id, DataDB.guardians[id]["name"], false, px, Vector2(x, ground_y + (i % 2) * 26.0), anim))
	var s_ids: Array = cfg["spirits"]
	var disp: Dictionary = DataDB.layout["spirit_display_scale"]
	for i in s_ids.size():
		var id: String = s_ids[i]
		var x := vp.x * (0.94 - 0.085 * i)
		var u := _unit(stage, id, DataDB.spirits[id]["name"], true, px, Vector2(x, ground_y + (i % 2) * 26.0), anim)
		u.scale = Vector2.ONE * float(disp.get(id, 1.0))
		units.append(u)

	if ResourceLoader.exists(LOGO_PATH):
		# 붓글씨 로고(2026-11-08): 높이를 맞추고 가운데에
		var logo := TextureRect.new()
		logo.texture = load(LOGO_PATH)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var lh := float(cfg["logo_height_px"])
		logo.size = Vector2(lh * logo.texture.get_width() / float(logo.texture.get_height()), lh)
		logo.position = Vector2((vp.x - logo.size.x) * 0.5, vp.y * 0.2)
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title = logo
	else:
		var l := UiStyle.label(Lang.t("액막이"), 150, Color("#fff1d0"), 18)
		l.add_theme_color_override("font_outline_color", Color("#3a1a10"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(vp.x, 200)
		l.position = Vector2(0, vp.y * 0.21)
		l.size.y = l.get_minimum_size().y
		title = l
	title.pivot_offset = title.size * 0.5
	add_child(title)
	var tag := UiStyle.label(cfg["tagline"], 46, UiStyle.GOLD, 10)
	tag.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.size = Vector2(vp.x, 70)
	tag.position = Vector2(0, title.position.y + title.size.y)
	add_child(tag)

	start_button = Hud.make_button(Lang.t("마당 지키러 가기"), UiStyle.GOLD)
	start_button.size = Vector2(520, 116)
	start_button.add_theme_font_size_override("font_size", 44)
	start_button.position = Vector2((vp.x - start_button.size.x) * 0.5, vp.y * 0.53)   # 제목과 캐릭터 사이(캐릭터 머리 위)
	start_button.pivot_offset = start_button.size * 0.5
	start_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		_start())
	add_child(start_button)
	# 설정(오른쪽 위)
	settings_button = Hud.make_button(Lang.t("설정"), Color("#e8dccb"))
	settings_button.size = Vector2(200, 80)
	settings_button.position = Vector2(vp.x - settings_button.size.x - 40, 36)
	settings_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		var sp := SettingsPanel.new()
		sp.allow_language = true
		add_child(sp))
	add_child(settings_button)
	# 도감(설정 왼쪽) — 로드맵 2d
	codex_button = Hud.make_button(Lang.t("도감"), Color("#e8dccb"))
	codex_button.size = settings_button.size
	codex_button.position = settings_button.position - Vector2(codex_button.size.x + 20, 0)
	codex_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		SceneFader.go_to("res://scenes/codex.tscn"))
	add_child(codex_button)
	# 도움말(도감 왼쪽) — 조작법을 판 밖에서도 볼 수 있게
	help_button = Hud.make_button(Lang.t("도움말"), Color("#e8dccb"))
	help_button.size = settings_button.size
	help_button.position = codex_button.position - Vector2(help_button.size.x + 20, 0)
	help_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		add_child(HelpPanel.new()))
	add_child(help_button)
	# 만든 사람(도움말 왼쪽, 2026-11-26) — 엔진·글꼴 고지를 끝맺음까지 가지 않아도 볼 수 있게
	credits_button = Hud.make_button(DataDB.layout["ending"]["menu_button"], Color("#e8dccb"))
	credits_button.size = settings_button.size
	credits_button.position = help_button.position - Vector2(credits_button.size.x + 20, 0)
	credits_button.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		GameState.ending_credits_only = true
		SceneFader.go_to("res://scenes/ending.tscn"))
	add_child(credits_button)
	_intro(tag)
	_ask_resume()


## 판 도중에 꺼졌으면(하던 판 기록이 남아 있으면) 그 판을 다시 할지 묻는다. 2026-11-24
var resume_panel: Control


func _ask_resume() -> void:
	var p := SaveManager.get_in_progress(DataDB.stage_order)
	if p.is_empty():
		return
	var stage_id := str(p["stage"])
	var cards: Array = p.get("cards", []) if p.get("cards") is Array else []
	resume_panel = load("res://view/resume_panel.gd").new().setup(DataLoader.stage_number(stage_id), str(DataDB.get_stage(stage_id).get("name", stage_id)))
	resume_panel.answered.connect(func(yes: bool):
		if yes:
			SceneFader.go_to(GameState.resume_stage(stage_id, cards))
		else:
			SaveManager.clear_in_progress())
	add_child(resume_panel)


func _unit(parent: Node, id: String, display_name: String, spirit: bool, px: float, pos: Vector2, anim: Dictionary) -> UnitView:
	var v := UnitView.new()
	v.setup(id, display_name, Color.html(DataDB.layout["placeholder_colors"].get(id, "#888888")), px, spirit, anim)
	v.position = pos
	parent.add_child(v)
	return v


## 배경: 전투와 같은 마당 그림(비율 유지하며 화면을 덮음) + 오른쪽 보라 안개 + 아래쪽을 조금 어둡게(글자·캐릭터가 잘 보이게).
func _build_background(cfg: Dictionary, vp: Vector2) -> void:
	bg = TextureRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(BattleView.BG_PATH):
		bg.texture = load(BattleView.BG_PATH)
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_SCALE
		# 전투와 같은 배치 규칙: 비율 유지, 오른쪽 끝(Gemini 워터마크 ✦)은 화면 밖. 대문 쪽이 오른쪽에 오도록 최대한 오른쪽으로
		var sc: Dictionary = DataDB.layout["scene"]
		var r := BattleView.bg_rect(bg.texture.get_size(), vp, vp.x, float(sc["bg_gate_center_frac"]), float(sc["bg_usable_width_frac"]))
		bg.position = r.position
		bg.size = r.size
	add_child(bg)
	var mist := Polygon2D.new()
	var mc := Color(Color.html(cfg["mist_color"]), float(cfg["mist_alpha"]))
	mist.polygon = PackedVector2Array([Vector2(vp.x * 0.55, 0), Vector2(vp.x, 0), Vector2(vp.x, vp.y), Vector2(vp.x * 0.55, vp.y)])
	mist.vertex_colors = PackedColorArray([Color(mc, 0.0), mc, mc, Color(mc, 0.0)])
	add_child(mist)
	var shade := Polygon2D.new()
	var dark := Color(0.08, 0.04, 0.03, 0.55)
	shade.polygon = PackedVector2Array([Vector2(0, vp.y * 0.45), Vector2(vp.x, vp.y * 0.45), Vector2(vp.x, vp.y), Vector2(0, vp.y)])
	shade.vertex_colors = PackedColorArray([Color(dark, 0.0), Color(dark, 0.0), dark, dark])
	add_child(shade)


## 등장: 제목이 툭 떨어지고 → 캐릭터들이 차례로 → 버튼. 1초 남짓.
func _intro(tag: Label) -> void:
	title.scale = Vector2(1.3, 1.3)
	title.modulate.a = 0.0
	tag.modulate.a = 0.0
	start_button.modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(title, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(title, "modulate:a", 1.0, 0.2)
	t.tween_property(tag, "modulate:a", 1.0, 0.25).set_delay(0.25)
	var gap := INTRO_STAGGER_SEC / maxf(units.size(), 1)   # 캐릭터가 늘어도 등장 전체 길이는 그대로
	for i in units.size():
		var u := units[i]
		u.modulate.a = 0.0
		t.tween_property(u, "modulate:a", 1.0, 0.15).set_delay(0.3 + gap * i)
		t.tween_callback(u.pop_in).set_delay(0.3 + gap * i)
	t.tween_property(start_button, "modulate:a", 1.0, 0.25).set_delay(0.8)


func _start() -> void:
	SceneFader.go_to("res://scenes/stage_select.tscn")
