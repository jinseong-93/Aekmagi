extends Control
## 마당(스테이지) 고르기. 앞 스테이지를 깨야 다음이 열린다.
## 2026-11-08 다듬기: 첫 화면과 같은 마당 배경(어둡게) + 한지 카드(번호 도장·이름·나오는 잡귀 그림·새 수호물 그림),
## 지킨 마당엔 붉은 "지킴" 도장, 다음에 할 마당은 금테가 은은히 빛남, 카드가 차례로 등장.

const COLS := 5
const SLOT := Vector2(300, 250)       # 칸 안 내용이 차지하는 크기
const FRAME_PAD := Vector2(10, 6)     # 나무 틀이 있으면 칸을 이만큼(사방) 키워 내용이 틀에 붙지 않게
const TAB_OFF := Color("#e8dccb")
const TAB_LOCKED := Color(0.16, 0.11, 0.09, 0.85)   # 잠긴 마당 칸과 같은 색
const NAME_PX := 30
const LINEUP_NAME_PX := 22
const NAME_MIN_PX := 24               # 긴 이름은 여기까지 줄여서 넣음(그래도 넘치면 …)
var slot_size := SLOT                 # 칸 전체 크기(틀 포함)
const GAP := 36.0
const ICON_PX := 58.0
const STAR_PX := 30.0

var star_total: Label
const PAPER := Color("#f1e2bf")
const INK := Color("#3a2418")
const SEAL := Color("#b8322a")

var slots := {}          # stage_id → Button
var yard_ids: Array = []   # 마당 탭 순서
var tabs := {}            # 마당 id → 탭 버튼
var current_yard := ""
var next_stage := ""     # 다음에 할(열렸고 아직 못 지킨 첫) 마당
var bg: TextureRect
var challenge_banner: Button   # 지금 마당의 도전 판 띠(없으면 null)


func _ready() -> void:
	var vp := get_viewport_rect().size
	_build_background(vp)
	var title := UiStyle.label(Lang.t("마당 고르기", "title"), 64, Color("#fff1d0"), 12)
	title.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	title.position = Vector2(80.0 + UiStyle.safe_left_px(vp), 50)   # 노치 피함
	add_child(title)
	# 모은 별 합계(제목 오른쪽)
	var star_max: int = DataDB.stage_order.size() * DataDB.balance["stars"].size()
	var big := StarIcon.make(true, 52.0)
	big.position = Vector2(title.position.x + title.get_minimum_size().x + 40.0, 62)
	add_child(big)
	star_total = UiStyle.label("%d / %d" % [SaveManager.total_stars(), star_max], 40, Color("#fff1d0"), 10)
	star_total.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	star_total.position = Vector2(big.position.x + 62.0, 58)
	add_child(star_total)
	var back := Hud.make_button(Lang.t("처음으로"), Color("#e8dccb"))
	back.size = Vector2(240, 84)
	back.position = Vector2(vp.x - back.size.x - 80, 56)
	back.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		SceneFader.go_to("res://scenes/main_menu.tscn"))
	add_child(back)

	for id in DataDB.stage_order:
		if SaveManager.is_unlocked(id, DataDB.stage_order) and not SaveManager.is_cleared(id):
			next_stage = id
			break
	# 마당 탭(2026-11-09 마당 2): 마당마다 10칸. 처음엔 다음에 할 마당이 있는 탭
	for id in DataDB.stage_order:
		var y := yard_id_of(id)
		if not yard_ids.has(y):
			yard_ids.append(y)
	var start_yard: String = yard_id_of(next_stage) if next_stage != "" else str(yard_ids[-1])
	if not Store.is_full() and not Store.is_free_yard(start_yard):
		start_yard = yard_ids.filter(func(y): return Store.is_free_yard(y)).back()   # 체험판: 잠긴 마당 대신 마지막 무료 마당
	if UiStyle.skin_box("card_skin"):
		slot_size = SLOT + FRAME_PAD * 2.0
	_build_tabs(vp, back.position.x)
	_build_lineup(vp)
	show_yard(start_yard)


## 화면 아래 빈 땅에 수호물들이 줄지어 서 있음(2026-11-11 사용자: "마당 고르기랑 출진 준비 아래쪽 채우기").
## 함께하는(열린) 수호물은 제 색으로 숨쉬고 이름, 아직 못 만난 수호물은 어두운 그림자 + 만날 마당. 탭을 막지 않음.
var lineup: Dictionary = {}       # 수호물 id → UnitView
var lineup_labels: Dictionary = {}   # 수호물 id → Label
var lineup_caption: Label


func _build_lineup(vp: Vector2) -> void:
	var cfg: Dictionary = DataDB.layout["stage_select"]
	var ids: Array = DataDB.guardians.keys()
	ids.sort_custom(func(a, b): return int(DataDB.guardians[a]["unlock_stage"]) < int(DataDB.guardians[b]["unlock_stage"]))
	var px := float(cfg["lineup_unit_px"])
	var gap := float(cfg["lineup_gap_px"])
	var safe := UiStyle.safe_left_px(vp)
	var x0 := safe + (vp.x - safe - gap * (ids.size() - 1)) * 0.5
	var feet_y := vp.y - float(cfg["lineup_feet_from_bottom_px"])
	var stage := Node2D.new()
	add_child(stage)
	var owned := 0
	for i in ids.size():
		var id: String = ids[i]
		var def: Dictionary = DataDB.guardians[id]
		var has := SaveManager.has_met_guardian(id, DataDB.guardians, DataDB.stage_order)
		var v := UnitView.new()
		v.setup(id, def["name"], Color.html(DataDB.layout["placeholder_colors"].get(id, "#888888")), px, false, DataDB.layout["anim"])
		v.position = Vector2(x0 + i * gap, feet_y)
		if has:
			owned += 1
		else:
			v.modulate = Color(Color.html(cfg["lineup_locked_tint"]), float(cfg["lineup_locked_alpha"]))
		stage.add_child(v)
		lineup[id] = v
		var text: String = def["name"] if has else str(cfg["lineup_locked_text"]) % int(def["unlock_stage"])
		var l := UiStyle.label(text, LINEUP_NAME_PX, Color("#fff1d0") if has else UiStyle.TEXT_DIM, 6 if has else 0)
		l.add_theme_color_override("font_outline_color", Color("#3a1a10"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.size = Vector2(gap, 32)
		l.position = Vector2(v.position.x - gap * 0.5, feet_y + 6)
		add_child(l)
		lineup_labels[id] = l
	lineup_caption = UiStyle.label(str(cfg["lineup_caption"]) % [owned, ids.size()], LINEUP_NAME_PX, Color("#fff1d0"), 6)
	lineup_caption.add_theme_color_override("font_outline_color", Color("#3a1a10"))
	lineup_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# 줄 왼쪽 빈 곳에 두 줄로(칸 바로 아래에 두면 칸에 가려짐 — 2026-11-11 화면 확인)
	lineup_caption.size = Vector2(x0 - gap * 0.5 - safe - 40.0, 70)
	lineup_caption.position = Vector2(safe + 40.0, feet_y - px * 0.5 - 35.0)
	add_child(lineup_caption)


func yard_id_of(stage_id: String) -> String:
	return str(DataDB.get_stage(stage_id).get("yard", "folk"))


var _tabs_right_x := 0.0


func _build_tabs(vp: Vector2, right_x: float) -> void:
	_tabs_right_x = right_x
	var w := 300.0
	var x := right_x - 40.0 - yard_ids.size() * (w + 16.0)
	for y in yard_ids:
		var cfg: Dictionary = DataDB.layout["yards"][y]
		var b := Hud.make_button(cfg["name"], TAB_OFF)
		b.size = Vector2(w, 72)
		b.position = Vector2(x, 62)
		b.add_theme_font_size_override("font_size", 28)
		var open := SaveManager.is_unlocked(_first_stage_of(y), DataDB.stage_order)
		var for_sale := not Store.is_full() and not Store.is_free_yard(y)   # 체험판에서 잠긴 마당(2026-12-08)
		b.disabled = not open and not for_sale
		# 잠긴 탭: Godot 기본 회색 상자 대신 잠긴 마당 칸과 같은 어두운 상자 + 흐린 글자
		b.add_theme_stylebox_override("disabled", UiStyle.box(TAB_LOCKED, Color(1, 1, 1, 0.1), 3, 18))
		b.add_theme_color_override("font_disabled_color", UiStyle.TEXT_DIM)
		b.pressed.connect(func():
			Audio.play_sfx("ui_tap")
			if not Store.is_full() and not Store.is_free_yard(y):
				open_purchase()   # 체험판: 잠긴 마당 탭은 "전체 열기" 창
			else:
				show_yard(y))
		add_child(b)
		tabs[y] = b
		if for_sale:
			_add_badge(b)
		x += w + 16.0


func _first_stage_of(y: String) -> String:
	for id in DataDB.stage_order:
		if yard_id_of(id) == y:
			return id
	return DataDB.stage_order[0]


## 마당 그림을 그 마당 것으로(탭을 바꾸면 배경도 바뀜).
func _set_bg(y: String) -> void:
	var cfg: Dictionary = DataDB.layout["yards"][y]
	var path := BattleView.yard_bg_path(cfg)
	if not ResourceLoader.exists(path):
		return
	var vp := get_viewport_rect().size
	bg.texture = load(path)
	var r := BattleView.bg_rect(bg.texture.get_size(), vp, vp.x, float(cfg["gate_frac"]), float(cfg["usable_frac"]))
	bg.position = r.position
	bg.size = r.size


## 한 마당의 10칸만 보여 줌(탭).
func show_yard(y: String) -> void:
	current_yard = y
	_set_bg(y)
	for k in tabs:
		var on: bool = k == y
		# 고른 탭은 다른 금빛 주요 버튼과 같은 구름 판, 나머지는 베이지 단색(2026-11-10 사용자: "탭 버튼 맞추고")
		Hud.style_button(tabs[k], UiStyle.GOLD if on else TAB_OFF)
	for id in slots:
		slots[id].queue_free()
	slots.clear()
	if challenge_banner:
		challenge_banner.queue_free()
		challenge_banner = null
	var vp := get_viewport_rect().size
	var ids: Array = DataDB.stage_order.filter(func(id): return yard_id_of(id) == y)
	var total_w := COLS * slot_size.x + (COLS - 1) * GAP
	var safe := UiStyle.safe_left_px(vp)
	var x0 := safe + (vp.x - safe - total_w) * 0.5
	var rows := ceili(ids.size() / float(COLS))
	var y0 := maxf(190.0, (vp.y - rows * slot_size.y - (rows - 1) * GAP) * 0.5 + 60.0)
	for i in ids.size():
		var id: String = ids[i]
		var slot := _make_slot(id, DataLoader.stage_number(id))
		slot.position = Vector2(x0 + (i % COLS) * (slot_size.x + GAP), y0 + (i / COLS) * (slot_size.y + GAP))
		slot.pivot_offset = slot_size * 0.5
		add_child(slot)
		slots[id] = slot
		# 등장: 차례로 톡
		slot.scale = Vector2(0.85, 0.85)
		slot.modulate.a = 0.0
		var t := slot.create_tween().set_parallel()
		t.tween_property(slot, "scale", Vector2.ONE, 0.22).set_delay(0.04 * i).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(slot, "modulate:a", 1.0, 0.15).set_delay(0.04 * i)
	_build_challenge(y, x0, total_w)


## 첫 화면과 같은 마당 그림(워터마크 자리 숨김·비율 유지)을 어둡게 깔아 카드가 잘 보이게.
func _build_background(vp: Vector2) -> void:
	var base := ColorRect.new()
	base.color = Color("#2b1d17")
	base.size = vp
	add_child(base)
	bg = TextureRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(bg)
	_set_bg("folk")
	var dim := ColorRect.new()
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.color = Color(0.08, 0.05, 0.04, 0.55)
	dim.size = vp
	add_child(dim)


func _make_slot(stage_id: String, number: int) -> Button:
	var stage := DataDB.get_stage(stage_id)
	var open := SaveManager.is_unlocked(stage_id, DataDB.stage_order) and Store.can_play(stage_id)
	var cleared := SaveManager.is_cleared(stage_id)
	var is_next := stage_id == next_stage
	var b := Button.new()
	b.size = slot_size
	b.disabled = not open
	var paper := PAPER if open else Color(0.16, 0.11, 0.09, 0.85)
	var border := UiStyle.GOLD if is_next else (Color("#8a6a4a") if open else Color(1, 1, 1, 0.1))
	var bw := 6 if is_next else 3
	b.add_theme_stylebox_override("normal", UiStyle.box(paper, border, bw, 18))
	b.add_theme_stylebox_override("hover", UiStyle.box(paper.lightened(0.06), border, bw, 18))
	b.add_theme_stylebox_override("pressed", UiStyle.box(paper.darkened(0.1), border, bw, 18))
	b.add_theme_stylebox_override("disabled", UiStyle.box(paper, border, bw, 18))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	# 카드와 같은 나무 틀 + 틀 안 한지색(잠긴 칸은 어두운 색) 바탕(2026-11-10 "남은 곳도 하나씩 맞춰줘" ④).
	# 다음에 할 마당은 금빛 테두리를 맨 위에. 틀 그림이 없으면 위의 단색 상자 그대로.
	var framed := UiStyle.add_wood_frame(b, paper) != null
	# 내용은 틀 안쪽 상자(c)에 예전 자리 그대로
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = SLOT
	c.position = (slot_size - SLOT) * 0.5
	b.add_child(c)
	b.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		_start(stage_id))

	# 번호 도장(붉은 네모 + 종이색 숫자)
	var stamp := Panel.new()
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.add_theme_stylebox_override("panel", UiStyle.box(SEAL if open else Color(1, 1, 1, 0.12), Color.TRANSPARENT, 0, 8))
	stamp.size = Vector2(52, 52)
	stamp.position = Vector2(18, 18)
	c.add_child(stamp)
	var num := UiStyle.label(str(number), 30, PAPER if open else UiStyle.TEXT_DIM, 0)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.size = stamp.size
	stamp.add_child(num)

	# 이름("3. 혼불 나는 밤" → 번호는 도장에 있으므로 뒤만)
	var full_name: String = stage.get("name", stage_id)
	var short_name := full_name.get_slice(". ", 1) if full_name.contains(". ") else full_name
	var name_w := SLOT.x - 100
	var name_px := NAME_PX
	while name_px > NAME_MIN_PX and UiStyle.FONT.get_string_size(short_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_px).x > name_w:
		name_px -= 2
	var name := UiStyle.label(short_name, name_px, INK if open else UiStyle.TEXT_DIM, 0)
	name.position = Vector2(82, 22 + (NAME_PX - name_px) * 0.5)
	name.size = Vector2(name_w, 44)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	c.add_child(name)

	if not open:
		var lock := UiStyle.label(Lang.t("앞 마당을 지키면 열려요"), 24, UiStyle.TEXT_DIM, 0)
		lock.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		lock.position = Vector2(20, 104)
		lock.size = Vector2(SLOT.x - 40, 40)
		lock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		c.add_child(lock)
		return b

	# 나오는 잡귀: 그림으로(처음 나오는 순서대로)
	var cap := UiStyle.label(Lang.t("나오는 잡귀"), 20, Color(INK, 0.65), 0)
	cap.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	cap.position = Vector2(20, 80)
	c.add_child(cap)
	var spirits: Array = []
	for ev in stage.get("spawns", []):
		if not spirits.has(ev["spirit"]):
			spirits.append(ev["spirit"])
	# 많으면(마당 2 섞기 판은 6종까지) 칸 폭에 맞게 그림을 줄임
	var px := minf(ICON_PX, (SLOT.x - 40.0) / maxf(spirits.size(), 1) - 6.0)
	for i in spirits.size():
		c.add_child(_icon(spirits[i], Vector2(20 + i * (px + 6), 108 + (ICON_PX - px) * 0.5), px))

	# 새 수호물(이 마당에서 처음 쓰는 카드)
	var new_cards: Array = []
	for id in stage.get("cards", []):
		if int(DataDB.guardians[id]["unlock_stage"]) == number and number > 1:
			new_cards.append(id)
	if not new_cards.is_empty():
		var nc := UiStyle.label(Lang.t("새 수호물", "slot"), 20, SEAL, 0)
		nc.position = Vector2(20, 180)
		c.add_child(nc)
		var icon_x := maxf(112.0, nc.position.x + UiStyle.FONT.get_string_size(nc.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 8.0)   # 글 뒤에(영어는 글이 길어도 안 겹치게)
		for i in new_cards.size():
			c.add_child(_icon(new_cards[i], Vector2(icon_x + i * (ICON_PX * 0.8 + 6), 172), ICON_PX * 0.8))

	if cleared:
		c.add_child(_cleared_seal())
		# 받은 별: "나오는 잡귀" 글자 오른쪽 빈 곳(아래쪽은 새 수호물 그림·지킴 도장과 겹침 — 2026-11-09 화면 확인)
		var got := SaveManager.get_stars(stage_id, DataDB.balance["stars"].size())
		for i in got.size():
			var st := StarIcon.make(got[i], STAR_PX)
			st.position = Vector2(SLOT.x - 18 - (got.size() - i) * (STAR_PX + 4), 74)
			c.add_child(st)
	if is_next:
		if framed:
			var gold := Panel.new()
			gold.name = "NextGold"
			gold.mouse_filter = Control.MOUSE_FILTER_IGNORE
			gold.add_theme_stylebox_override("panel", UiStyle.box(Color.TRANSPARENT, UiStyle.GOLD, 6, 14))
			gold.size = slot_size
			b.add_child(gold)
		var t := b.create_tween().set_loops()
		t.tween_property(b, "self_modulate", Color(1.12, 1.08, 0.95), 0.8).set_trans(Tween.TRANS_SINE)
		t.tween_property(b, "self_modulate", Color.WHITE, 0.8).set_trans(Tween.TRANS_SINE)
	return b


func _icon(id: String, pos: Vector2, px: float = ICON_PX) -> Control:
	var c := UiStyle.char_icon(id, px)
	c.position = pos
	return c


## 지킨 마당: 오른쪽 아래에 비스듬한 붉은 "지킴" 도장.
func _cleared_seal() -> Control:
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiStyle.box(Color(SEAL, 0.12), SEAL, 4, 10))
	p.size = Vector2(96, 58)
	p.position = Vector2(SLOT.x - p.size.x - 18, SLOT.y - p.size.y - 18)
	p.pivot_offset = p.size * 0.5
	p.rotation = -0.18
	var l := UiStyle.label(Lang.t("지킴"), 28, SEAL, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.size = p.size
	UiStyle.fit_label(l, 16.0)
	p.add_child(l)
	return p


func _start(stage_id: String) -> void:
	if SceneFader.busy:
		return
	SceneFader.go_to(GameState.begin_stage(stage_id))   # 카드가 많은 판(마당 2)은 출진 준비로


## 도전 판 띠(2026-11-26 사용자: 별 쓸모 "도전 판 열기"): 마당 칸 위 한 줄. 그 마당을 모두 지키고 별을 모으면 열림.
func _build_challenge(y: String, x0: float, w: float) -> void:
	var id := DataDB.challenge_of_yard(y)
	if id == "":
		return
	var cc: Dictionary = DataDB.layout["challenge"]
	var stage := DataDB.get_stage(id)
	var open := GameState.challenge_open(id) and Store.can_play(id)
	var cleared := SaveManager.is_cleared(id)
	var h := float(cc["banner_h"])
	var b := Button.new()
	b.name = "Challenge"
	b.size = Vector2(w, h)
	b.position = Vector2(x0, float(cc["banner_y"]))
	b.disabled = not open
	var paper := Color("#3a1712") if open else TAB_LOCKED
	var border := UiStyle.GOLD if open and not cleared else Color(1, 1, 1, 0.12)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var p := paper.lightened(0.06) if st == "hover" else (paper.darkened(0.1) if st == "pressed" else paper)
		b.add_theme_stylebox_override(st, UiStyle.box(p, border, 4 if open else 2, 16))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.pressed.connect(func():
		Audio.play_sfx("ui_tap")
		_start(id))
	add_child(b)
	challenge_banner = b
	# 붉은 "도전" 도장
	var seal := Panel.new()
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.add_theme_stylebox_override("panel", UiStyle.box(SEAL if open else Color(1, 1, 1, 0.12), Color.TRANSPARENT, 0, 10))
	var sl := UiStyle.label(cc["label"], 30, PAPER if open else UiStyle.TEXT_DIM, 0)
	var sl_w := UiStyle.font_for(30).get_string_size(sl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
	seal.size = Vector2(maxf(96.0, sl_w + 28.0), h - 28)   # 영어("Challenge")는 도장을 넓힘
	seal.position = Vector2(18, 14)
	b.add_child(seal)
	sl.size = seal.size
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	seal.add_child(sl)
	var full_name: String = stage.get("name", id)
	var short_name := full_name.get_slice(". ", 1) if full_name.contains(". ") else full_name
	var name := UiStyle.label(short_name, 32, Color("#fff1d0") if open else UiStyle.TEXT_DIM, 0)
	name.position = Vector2(seal.position.x + seal.size.x + 22.0, (h - 46) * 0.5)
	name.size = Vector2(440 + 136 - name.position.x, 46)
	UiStyle.fit_label(name, 0.0, 22)
	name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_child(name)
	# 나오는 잡귀(열렸을 때만)
	if open:
		var spirits: Array = []
		for ev in stage.get("spawns", []):
			if not spirits.has(ev["spirit"]):
				spirits.append(ev["spirit"])
		var px := 52.0
		for i in spirits.size():
			b.add_child(_icon(spirits[i], Vector2(590 + i * (px + 8), (h - px) * 0.5), px))
	# 오른쪽 글: 잠김(별 몇 개 필요) / 열림 / 이김
	var stars := GameState.yard_stars(y)
	var need := int(stage["challenge"]["stars_required"])
	var text: String = str(cc["cleared_text"]) if cleared else (str(cc["open_text"]) if open else str(cc["locked_text"]) % [need, stars.x])
	var info := UiStyle.label(text, 24, SEAL.lightened(0.35) if cleared else (UiStyle.GOLD if open else UiStyle.TEXT_DIM), 0)
	info.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	info.size = Vector2(w - 620 if not open else 520, 40)
	info.position = Vector2(w - info.size.x - 28, (h - 40) * 0.5)
	b.add_child(info)
	if open and not cleared:
		var t := b.create_tween().set_loops()
		t.tween_property(b, "self_modulate", Color(1.15, 1.08, 0.95), 0.9).set_trans(Tween.TRANS_SINE)
		t.tween_property(b, "self_modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)


## 체험판에서 잠긴 마당 탭 위 작은 붉은 도장("전체판").
func _add_badge(tab: Button) -> void:
	var badge := Panel.new()
	badge.name = "SaleBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_theme_stylebox_override("panel", UiStyle.box(SEAL, Color.TRANSPARENT, 0, 8))
	var l := UiStyle.label(DataDB.layout["store"]["tab_badge"], 18, PAPER, 0)
	l.add_theme_font_override("font", UiStyle.FONT_REGULAR)
	badge.size = Vector2(l.get_minimum_size().x + 16.0, 28)
	badge.position = Vector2(tab.size.x - badge.size.x - 6.0, -14.0)
	l.size = badge.size
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.add_child(l)
	tab.add_child(badge)


var purchase_panel: PurchasePanel   # 열려 있을 때만(테스트용)


## "전체 열기" 창. 사면 탭을 다시 만들어 잠금 표시를 걷는다.
func open_purchase() -> void:
	if purchase_panel != null:
		return
	purchase_panel = PurchasePanel.new()
	add_child(purchase_panel)
	purchase_panel.purchased.connect(func():
		for k in tabs:
			tabs[k].queue_free()
		tabs.clear()
		_build_tabs(get_viewport_rect().size, _tabs_right_x)
		show_yard(current_yard))
	purchase_panel.closed.connect(func(): purchase_panel = null)
