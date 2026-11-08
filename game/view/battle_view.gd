class_name BattleView
extends Node2D
## 전장 그리기: 배경·담장·돌길 칸·유닛·투사체·부적·줄 연출.
## BattleSim 시그널을 받아 노드를 만들고 지우며, 위치는 sim 값을 읽어 옮긴다(읽기만).
## 틱(30Hz) 사이 움직임은 prev_x→x 보간(alpha)으로 부드럽게 보인다.

var sim: BattleSim
var lay: BattleLayout
var alpha := 0.0
var camera: Camera2D   # battle.gd가 넣어 줌(없으면 화면 당기기 생략)   # 바깥(battle.gd)이 매 프레임 넣어 준다: 다음 틱까지 진행 비율

var _units: Node2D
var _shots: Node2D
var _drops: Node2D
var _fx: Node2D
var _views := {}            # uid → Node2D
var _emergency_marks: Array[Control] = []
var _selected_card := ""
var _bg_texture: Texture2D

const BG_PATH := "res://assets/bg/yard_folk.png"   # 민속촌 마당(2026-11-08). 원본 art_raw/bg/yard_folk.png


func setup(battle: BattleSim, layout: BattleLayout) -> void:
	sim = battle
	lay = layout
	_units = Node2D.new()
	_units.y_sort_enabled = true
	_shots = Node2D.new()
	_drops = Node2D.new()
	_fx = Node2D.new()
	if ResourceLoader.exists(BG_PATH):
		_bg_texture = load(BG_PATH)
	_build_gate_mist()   # 캐릭터보다 뒤
	for n in [_units, _shots, _drops, _fx]:
		add_child(n)
	_build_emergency_marks()

	sim.guardian_placed.connect(_on_guardian_placed)
	sim.guardian_hit.connect(_on_guardian_hit)
	sim.guardian_died.connect(func(g): _on_guardian_died(g, "shatter"))    # 부서짐: 파편 + 약한 흔들림
	sim.guardian_removed.connect(func(g): _on_guardian_died(g, "dust"))    # 거두기: 가벼운 먼지
	sim.guardian_spent.connect(func(g): _on_guardian_died(g, "fade"))      # 능력을 다 쓰고 떠남
	sim.guardian_died.connect(func(_g): Audio.play_sfx("guardian_die"))   # 소리는 부서질 때만
	sim.smash_windup_started.connect(_on_smash_windup)
	sim.smashed.connect(_on_smashed)
	sim.spirit_spawned.connect(_on_spirit_spawned)
	sim.spirit_hit.connect(_on_spirit_hit)
	sim.spirit_died.connect(_on_spirit_died)
	sim.spirit_died.connect(func(_s): Audio.play_sfx("spirit_die"))   # 분열(spirit_split)은 따로 split 소리
	sim.projectile_fired.connect(_on_projectile_fired)
	sim.projectile_removed.connect(_on_projectile_removed)
	sim.drop_spawned.connect(_on_drop_spawned)
	sim.drop_removed.connect(_on_drop_removed)
	sim.emergency_fired.connect(_on_emergency_fired)
	sim.puddle_changed.connect(func(_r, _c, _on): queue_redraw())
	sim.spirit_split.connect(_on_spirit_died)   # 분열해 사라질 때도 흩어지는 연출
	sim.spirit_split.connect(_on_spirit_split)
	sim.battle_ended.connect(_on_battle_ended)
	queue_redraw()


func set_selected_card(card_id: String) -> void:
	_selected_card = card_id
	queue_redraw()


# ---------------------------------------------------------
# 배경·칸
# ---------------------------------------------------------

func _draw() -> void:
	var vp := lay.viewport_size
	var g := lay.grid_rect()
	var spawn_x := g.end.x
	if _bg_texture != null:
		draw_texture_rect(_bg_texture, _bg_rect(), false)
	else:
		# 그림이 없을 때(그레이박스): 왼쪽 노을빛 → 오른쪽 보라 안개 (세로 띠로 근사)
		var steps := 48
		for i in steps:
			var t := float(i) / (steps - 1)
			var c := Color("#e98c55").lerp(Color("#4a3a6b"), t)
			draw_rect(Rect2(vp.x * i / steps, 0, vp.x / steps + 1, vp.y), c)
		draw_rect(Rect2(0, g.position.y - 12, vp.x, g.size.y + 24), Color(0.27, 0.19, 0.16, 0.35))
		draw_rect(Rect2(spawn_x, g.position.y - 12, vp.x - spawn_x, g.size.y + 24), Color(0.32, 0.24, 0.48, 0.45))
		draw_rect(Rect2(spawn_x + 6, g.position.y - 12, 10, g.size.y + 24), Color(0.2, 0.12, 0.12, 0.6))
	# 박석(돌 바닥) 칸: 아주 옅은 돌 + 어두운 줄눈. 칸마다 밝기를 조금씩 달리해 판이 아니라 깔린 돌처럼(체크무늬 아님)
	var sc: Dictionary = lay.L["scene"]
	var stone := Color.html(sc["cell_fill"])
	var seam := Color(Color.html(sc["cell_seam"]), float(sc["cell_seam_alpha"]))
	for r in lay.rows:
		for c in lay.cols:
			var rect := lay.cell_rect(r, c).grow(-float(sc["cell_gap_px"]))
			var fill := Color(stone, float(sc["cell_fill_alpha"]) + float(sc["cell_fill_jitter"]) * stone_jitter(r, c))
			if _selected_card == UiStyle.REMOVE_TOOL:
				if sim.guardian_at(r, c) != null:
					fill = Color(UiStyle.DANGER, 0.28)   # 거둘 수 있는 칸
			elif _selected_card != "" and sim.can_place(_selected_card, r, c) == BattleSim.PlaceError.OK:
				fill = Color(stone, float(sc["cell_place_alpha"]))   # 놓을 수 있는 칸
			draw_style_box(UiStyle.box(fill, seam, 2, int(sc["cell_radius_px"])), rect)
	# 물웅덩이(물귀신이 지나간 칸): 칸 아래쪽 납작한 물빛 타원
	var puddle_c := Color.html(lay.L["puddle_color"])
	for key in sim.puddles:
		var cr := lay.cell_rect(key.x, key.y)
		var center := Vector2(cr.get_center().x, cr.end.y - lay.cell * 0.2)
		draw_set_transform(center, 0.0, Vector2(1.0, 0.32))
		draw_circle(Vector2.ZERO, lay.cell * 0.42, Color(puddle_c, 0.55))
		draw_circle(Vector2(-lay.cell * 0.1, -lay.cell * 0.06), lay.cell * 0.18, Color(puddle_c.lightened(0.5), 0.45))
		draw_set_transform(Vector2.ZERO)
	# 담장
	var w := lay.wall_rect()
	# 담장 칸: 배경 그림의 담이 비치도록 옅게만 덮고, 마당과의 경계선만 진하게
	var wall_c := Color.html(sc["wall_color"])
	draw_rect(Rect2(w.position.x, w.position.y - 12, w.size.x, w.size.y + 24), Color(wall_c, float(sc["wall_alpha"])))
	draw_rect(Rect2(w.end.x - 14, w.position.y - 12, 14, w.size.y + 24), Color(wall_c, float(sc["wall_edge_alpha"])))
	for r in lay.rows:  # 기와 줄눈
		draw_line(Vector2(w.position.x, lay.grid_top() + r * lay.cell), Vector2(w.end.x, lay.grid_top() + r * lay.cell), Color(0, 0, 0, 0.25), 2.0)
	# 패배한 줄 강조
	if sim.result == BattleSim.Result.LOST and sim.breached_row >= 0:
		var lane := Rect2(w.position.x, lay.grid_top() + sim.breached_row * lay.cell, g.end.x - w.position.x, lay.cell)
		draw_rect(lane, Color(UiStyle.DANGER, 0.28))
		draw_rect(lane, UiStyle.DANGER, false, 6.0)


## 배경 그림을 그릴 자리: 높이는 화면에 맞추고, 그림 속 대문 가운데(gate_frac)를 잡귀 등장 위치(spawn_px)에 맞춘다.
## 단 그림의 쓸 수 있는 부분(usable_frac — 오른쪽 끝 Gemini 워터마크 ✦ 제외)이 화면 가로를 다 덮도록 밀 수 있는 만큼만 민다.
## 그림 비율은 그대로 둔다: 가로가 모자라면 통째로 키우고, 넘치는 아래쪽(빈 마당)이 잘린다(위쪽 풍경은 지킴).
static func bg_rect(tex_size: Vector2, vp: Vector2, spawn_px: float, gate_frac: float, usable_frac: float = 1.0) -> Rect2:
	var s := maxf(vp.y / tex_size.y, vp.x / (tex_size.x * usable_frac))
	var size := tex_size * s
	var x := minf(maxf(spawn_px - gate_frac * size.x, vp.x - size.x * usable_frac), 0.0)   # 왼쪽이 비는 것이 가장 나쁨 → 0을 마지막에
	return Rect2(x, 0, size.x, size.y)


func _bg_rect() -> Rect2:
	var sc: Dictionary = lay.L["scene"]
	return bg_rect(_bg_texture.get_size(), lay.viewport_size, lay.x_to_px(float(sim.balance["lane"]["spawn_x_cells"])),
		float(sc["bg_gate_center_frac"]), float(sc["bg_usable_width_frac"]))


## 문 앞 보라 안개: 그림 속 문 가운데에서 왼쪽으로 옅어지며 마당 몇 칸까지 흘러듦. 잡귀가 어디서 오는지 보이게.
## 가만히 있지 않고 천천히 숨쉬듯 짙어졌다 옅어짐. 그리기만 하고 판정과 무관.
func _build_gate_mist() -> void:
	var cfg: Dictionary = lay.L["scene"]["gate_mist"]
	var gate_x := lay.x_to_px(float(sim.balance["lane"]["spawn_x_cells"]))
	if _bg_texture != null:
		var r := _bg_rect()
		gate_x = r.position.x + r.size.x * float(lay.L["scene"]["bg_gate_center_frac"])
	var g := lay.grid_rect()
	var top := g.position.y - float(cfg["rise_px"])
	var x0 := gate_x - float(cfg["reach_px"])
	var vp := lay.viewport_size
	var c := Color(Color.html(cfg["color"]), float(cfg["alpha"]))
	var clear := Color(c, 0.0)
	var mist := Polygon2D.new()
	mist.name = "GateMist"
	# 왼쪽(투명) → 문(짙음) → 오른쪽 끝(짙음). 위·아래 가장자리는 조금 옅게
	mist.polygon = PackedVector2Array([Vector2(x0, top), Vector2(gate_x, top), Vector2(vp.x, top),
		Vector2(vp.x, g.end.y), Vector2(gate_x, g.end.y), Vector2(x0, g.end.y)])
	var edge := Color(c, c.a * 0.55)
	mist.vertex_colors = PackedColorArray([clear, edge, edge, edge, c, clear])
	add_child(mist)
	var t := mist.create_tween().set_loops()
	var half := float(cfg["breath_sec"]) * 0.5
	t.tween_property(mist, "modulate:a", float(cfg["breath_min"]), half).set_trans(Tween.TRANS_SINE)
	t.tween_property(mist, "modulate:a", 1.0, half).set_trans(Tween.TRANS_SINE)


## 칸마다 고정된 -1~1 값(같은 칸은 항상 같음 — 화면용이라 시뮬레이션 RNG를 쓰지 않음).
static func stone_jitter(r: int, c: int) -> float:
	return float((r * 7 + c * 13 + r * c * 5) % 9) / 4.0 - 1.0


func _build_emergency_marks() -> void:
	var w := lay.wall_rect()
	for r in lay.rows:
		var mark := EmergencyTalismanView.new()
		mark.setup(lay.L["emergency_mark"])
		mark.position = Vector2(w.position.x + (w.size.x - 14 - mark.size.x) * 0.5, lay.row_center_y(r) - mark.size.y * 0.5)
		add_child(mark)
		_emergency_marks.append(mark)


# ---------------------------------------------------------
# 매 프레임 위치 갱신 (읽기만)
# ---------------------------------------------------------

func _process(_delta: float) -> void:
	var slow_tint := Color.html(lay.L["slow_tint"])
	var display_scale: Dictionary = lay.L["spirit_display_scale"]
	for s in sim.spirits:
		var v: Node2D = _views.get(s.uid)
		if v:
			var sx := lerpf(s.prev_x, s.x, alpha)
			var hop := 0.0
			if sim.is_leaping(s):  # 수호물 위를 뛰어넘는 중: 칸 안 위치에 따라 포물선
				hop = sin(PI * (sx - floor(sx))) * float(lay.L["anim"]["leap_height_px"])
			v.position = Vector2(lay.x_to_px(sx), lay.row_feet_y(s.row) - hop)
			v.set_tint(slow_tint if s.slow_factor < 1.0 else Color.WHITE)
			v.scale = Vector2.ONE * spirit_visual_scale(float(display_scale.get(s.def_id, 1.0)), s.size_factor, lay.L, lay.cell)
			if s.attacking:
				v.bite()   # 막혀서 무는 중: 간격 두고 덥석
	for p in sim.projectiles:
		var v: Node2D = _views.get(p.uid)
		if v:
			v.position = Vector2(lay.x_to_px(lerpf(p.prev_x, p.x, alpha)), lay.row_center_y(p.row) - lay.cell * 0.12)
	var now := sim.time_sec + alpha * sim.dt
	for d in sim.drops:
		var v: Node2D = _views.get(d.uid)
		if v:
			v.position = _drop_pos(d, now)
			var left := d.expire_time - now
			v.modulate.a = 1.0 if left > 2.0 else (0.35 + 0.65 * absf(sin(now * 9.0)))


## 잡귀 화면 크기: 그림별 기본 배율 × (커진 만큼의 일부만) — 그리고 키가 줄 높이의 몇 배를 넘지 않게.
## 그슨대가 2배까지 커지면 줄 두 개를 덮어 어느 줄 적인지 헷갈렸음(2026-11-08). 판정상 크기(체력·공격)는 그대로.
static func spirit_visual_scale(display: float, size_factor: float, L: Dictionary, cell: float) -> float:
	var grown := display * (1.0 + (size_factor - 1.0) * float(L["spirit_growth_visual_ratio"]))
	var cap := float(L["spirit_max_height_cells"]) * cell / float(L["unit_box_px"])
	return minf(grown, cap)


func _drop_pos(d: BattleSim.Drop, now: float) -> Vector2:
	var land := Vector2(lay.x_to_px(d.x), lay.row_center_y(d.row) + lay.cell * 0.18)
	if d.kind == BattleSim.DropKind.PRODUCED:
		land += Vector2(lay.cell * 0.22, -lay.cell * 0.25)
		var k := clampf((now - d.spawn_time) / 0.3, 0.0, 1.0)
		return land + Vector2(0, -40.0 * sin(k * PI))
	var fall := maxf(d.land_time - d.spawn_time, 0.001)
	var t := clampf((now - d.spawn_time) / fall, 0.0, 1.0)
	var start := Vector2(land.x, lay.grid_top() - lay.cell * 0.3)
	return start.lerp(land, t)


## 화면 위치에서 가장 가까운 부적 uid (없으면 -1). 입력 매핑용.
## 누른 곳의 잡귀(그림 영역 안, 여럿이면 누른 점과 가장 가까운 것). 없으면 null.
func spirit_at(pos: Vector2) -> BattleSim.Spirit:
	var best: BattleSim.Spirit = null
	var best_d := INF
	for s in sim.spirits:
		if not _views.has(s.uid):
			continue
		var r := unit_rect(s.uid)
		if r.has_point(pos):
			var d := absf(pos.x - r.get_center().x)
			if d < best_d:
				best_d = d
				best = s
	return best


## 유닛 그림이 화면에서 차지하는 대략의 영역(발끝 기준 네모).
func unit_rect(uid: int) -> Rect2:
	var v: UnitView = _views.get(uid)
	if v == null:
		return Rect2()
	var h := v.box_px * v.scale.y
	var w := h * 0.9
	return Rect2(v.position.x - w * 0.5, v.position.y - h, w, h)


func drop_at(pos: Vector2) -> int:
	var best := -1
	var best_d := float(lay.L["drop_tap_radius_px"])
	for d in sim.drops:
		var v: Node2D = _views.get(d.uid)
		if v and v.position.distance_to(pos) <= best_d:
			best_d = v.position.distance_to(pos)
			best = d.uid
	return best


# ---------------------------------------------------------
# 시그널 → 노드
# ---------------------------------------------------------

func _on_guardian_placed(g: BattleSim.Guardian) -> void:
	Audio.play_sfx("place")
	var v := UnitView.new()
	v.setup(g.def_id, sim.guardian_defs[g.def_id]["name"], lay.placeholder_color(g.def_id), float(lay.L["unit_box_px"]), false, lay.L["anim"])
	v.position = Vector2(lay.x_to_px(g.center_x()), lay.row_feet_y(g.row))
	if lay.L["glow"].has(g.def_id):
		v.add_glow(lay.L["glow"][g.def_id])
	_units.add_child(v)
	_views[g.uid] = v
	v.pop_in()
	queue_redraw()


func _on_guardian_hit(g: BattleSim.Guardian) -> void:
	var v: UnitView = _views.get(g.uid)
	if v:
		v.show_hp(g.hp / g.max_hp)
		v.chomp()  # 먹히는 중임을 보여 줌(간격 두고)


func _on_guardian_died(g: BattleSim.Guardian, how: String = "fade") -> void:
	var v: UnitView = _views.get(g.uid)
	_views.erase(g.uid)
	if v:
		match how:
			"shatter":
				v.shatter()
				_shake(float(lay.L["anim"]["destroy_shake_px"]), 0.15)
			"dust":
				v.shatter(true)
			_:
				v.vanish()
	queue_redraw()


func _on_spirit_spawned(s: BattleSim.Spirit) -> void:
	if sim.spirit_defs[s.def_id].get("boss", false):
		_camera_punch(Vector2(lay.x_to_px(minf(s.x, lay.cols)), lay.row_center_y(s.row)))
	if sim.spirit_defs[s.def_id].has("spawn_sfx"):
		Audio.play_sfx(sim.spirit_defs[s.def_id]["spawn_sfx"])
	var v := UnitView.new()
	v.setup(s.def_id, sim.spirit_defs[s.def_id]["name"], lay.placeholder_color(s.def_id), float(lay.L["unit_box_px"]), true, lay.L["anim"])
	v.position = Vector2(lay.x_to_px(s.x), lay.row_feet_y(s.row))
	if lay.L["glow"].has(s.def_id):
		v.add_glow(lay.L["glow"][s.def_id])
	v.modulate.a = 0.0
	create_tween().tween_property(v, "modulate:a", 1.0, 0.4)
	_units.add_child(v)
	_views[s.uid] = v


func _on_spirit_hit(s: BattleSim.Spirit) -> void:
	var v: UnitView = _views.get(s.uid)
	Audio.play_sfx("hit")
	if v:
		v.hit()
		v.show_hp(s.hp / s.max_hp)


func _on_spirit_died(s: BattleSim.Spirit) -> void:
	var v: UnitView = _views.get(s.uid)
	_views.erase(s.uid)
	if v:
		v.dissolve()


func _on_projectile_fired(p: BattleSim.Projectile) -> void:
	Audio.play_sfx("shoot_light" if p.effects.has("slow_factor") else "shoot")
	var v := ProjectileView.new()
	v.size_px = float(lay.L["projectile_size_px"])
	var colors: Dictionary = lay.L["projectile_colors"]
	v.color = Color.html(colors.get(p.source_id, colors["default"]))
	v.position = Vector2(lay.x_to_px(p.x), lay.row_center_y(p.row) - lay.cell * 0.12)
	_shots.add_child(v)
	_views[p.uid] = v
	var g := sim.guardian_at(p.row, int(p.x))
	if g and _views.has(g.uid):
		_views[g.uid].attack()
	_muzzle(v.position, v.color)


## 쏘는 순간 입(투사체 나오는 자리)에서 작게 번쩍(일반 사건: 작고 짧게).
func _muzzle(pos: Vector2, color: Color) -> void:
	var anim: Dictionary = lay.L["anim"]
	var f := ProjectileView.new()
	f.size_px = float(anim["muzzle_size_px"])
	f.color = color.lightened(0.45)
	f.position = pos
	f.scale = Vector2(0.4, 0.4)
	_fx.add_child(f)
	var t := create_tween().set_parallel()
	t.tween_property(f, "scale", Vector2(1.2, 0.9), anim["muzzle_sec"]).set_ease(Tween.EASE_OUT)
	t.tween_property(f, "modulate:a", 0.0, anim["muzzle_sec"])
	t.chain().tween_callback(f.queue_free)


func _on_projectile_removed(p: BattleSim.Projectile) -> void:
	var v: ProjectileView = _views.get(p.uid)
	_views.erase(p.uid)
	if v:
		if p.hit:  # 일반 사건: 맞은 자리에 작은 불꽃만(흔들림 없음)
			_impact(Vector2(lay.x_to_px(p.x), v.position.y), v.color)
		v.queue_free()


func _impact(pos: Vector2, color: Color) -> void:
	var anim: Dictionary = lay.L["anim"]
	var burst := ProjectileView.new()
	burst.size_px = float(anim["impact_size_px"])
	burst.color = color
	burst.position = pos
	burst.scale = Vector2(0.5, 0.5)
	_fx.add_child(burst)
	var t := create_tween().set_parallel()
	t.tween_property(burst, "scale", Vector2(1.3, 1.3), anim["impact_sec"]).set_ease(Tween.EASE_OUT)
	t.tween_property(burst, "modulate:a", 0.0, anim["impact_sec"])
	t.chain().tween_callback(burst.queue_free)


## 배치가 안 된 칸: 붉게 번쩍 + 짧은 이유(있으면). 입력 피드백이라 흔들림 없이.
func flash_cell(row: int, col: int, text: String) -> void:
	Audio.play_sfx("reject")
	var r := lay.cell_rect(row, col)
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(UiStyle.DANGER, 0.4)
	flash.position = r.position
	flash.size = r.size
	_fx.add_child(flash)
	var t := create_tween()
	t.tween_property(flash, "color:a", 0.0, 0.35)
	t.tween_callback(flash.queue_free)
	if text == "":
		return
	var l := UiStyle.label(text, 30, Color.WHITE, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(lay.cell * 1.6, 44)
	l.position = Vector2(r.get_center().x - l.size.x * 0.5, r.position.y - 6)
	_fx.add_child(l)
	var sec: float = lay.L["anim"]["reject_text_sec"]
	var lt := create_tween().set_parallel()
	lt.tween_property(l, "position:y", l.position.y - 30, sec).set_ease(Tween.EASE_OUT)
	lt.tween_property(l, "modulate:a", 0.0, sec).set_delay(sec * 0.5)
	lt.chain().tween_callback(l.queue_free)


func _on_drop_spawned(d: BattleSim.Drop) -> void:
	var v := DropView.new()
	v.setup(float(lay.L["drop_size_px"]))
	v.position = _drop_pos(d, sim.time_sec)
	_drops.add_child(v)
	_views[d.uid] = v


## 주운 부적은 HUD의 부적 칸(target)으로 날아간다. 사라진 부적은 흐려진다.
var collect_target := Vector2.ZERO

func _on_drop_removed(d: BattleSim.Drop, collected: bool) -> void:
	var v: Node2D = _views.get(d.uid)
	_views.erase(d.uid)
	if v == null:
		return
	var t := create_tween()
	if collected:
		Audio.play_sfx("collect")
		v.modulate.a = 1.0
		t.set_parallel()
		t.tween_property(v, "position", collect_target, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(v, "scale", Vector2(0.55, 0.55), 0.35)
		t.chain().tween_callback(v.queue_free)
	else:
		t.tween_property(v, "modulate:a", 0.0, 0.2)
		t.tween_callback(v.queue_free)


## 보스 분열(중요 사건): 그림자가 터지듯 고리가 퍼지고 약한 흔들림 + 햅틱.
func _on_spirit_split(s: BattleSim.Spirit) -> void:
	var anim: Dictionary = lay.L["anim"]
	var center := Vector2(lay.x_to_px(s.x), lay.row_feet_y(s.row) - lay.cell * 0.5)
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", UiStyle.box(Color(0.25, 0.15, 0.4, 0.35), Color("#b8a6ff"), 8, 999))
	var size := Vector2.ONE * lay.cell * 1.2
	ring.size = size
	ring.position = center - size * 0.5
	ring.pivot_offset = size * 0.5
	ring.scale = Vector2(0.3, 0.3)
	_fx.add_child(ring)
	var t := create_tween().set_parallel()
	t.tween_property(ring, "scale", Vector2(2.2, 2.2), 0.4).set_ease(Tween.EASE_OUT)
	t.tween_property(ring, "modulate:a", 0.0, 0.45)
	t.chain().tween_callback(ring.queue_free)
	_shake(float(anim["split_shake_px"]), 0.25)
	Haptics.buzz("split", lay.L)
	Audio.play_sfx("split")


func _on_smash_windup(g: BattleSim.Guardian, sec: float) -> void:
	var v: UnitView = _views.get(g.uid)
	if v:
		v.windup(sec)
	# 치켜드는 소리는 '끝'이 강타 순간과 겹쳐야 한다(소리가 먼저 끝나면 빈 틈이 생김) → 늦게 시작
	var delay := windup_sfx_delay(sec)
	if delay <= 0.0:
		Audio.play_sfx("smash_windup")
	else:
		get_tree().create_timer(delay).timeout.connect(func():
			if is_instance_valid(v) and not v.is_queued_for_deletion():
				Audio.play_sfx("smash_windup"))


## 준비 시간이 sec일 때 치켜드는 소리를 몇 초 뒤에 시작해야 강타 순간에 끝나는지.
static func windup_sfx_delay(sec: float) -> float:
	return maxf(0.0, sec - Audio.sfx_length("smash_windup"))


## 도깨비 강타(중요 사건): 범위 칸이 번쩍 + 충격파 테두리가 퍼짐 + 약한 화면 흔들림.
func _on_smashed(row: int, col: int, radius: int) -> void:
	var anim: Dictionary = lay.L["anim"]
	var c := Color.html(anim["smash_color"])
	var top_left := lay.cell_rect(row - radius, col - radius).position
	var area := Rect2(top_left, Vector2((2 * radius + 1) * lay.cell, (2 * radius + 1) * lay.cell))
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash.color = Color(c, 0.55)
	flash.position = area.position
	flash.size = area.size
	_fx.add_child(flash)
	var ring := Panel.new()
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring.add_theme_stylebox_override("panel", UiStyle.box(Color.TRANSPARENT, c, 10, 28))
	ring.position = area.position
	ring.size = area.size
	ring.pivot_offset = area.size * 0.5
	ring.scale = Vector2(0.4, 0.4)
	_fx.add_child(ring)
	var t := create_tween().set_parallel()
	t.tween_property(flash, "color:a", 0.0, 0.35)
	t.tween_property(ring, "scale", Vector2(1.08, 1.08), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(ring, "modulate:a", 0.0, 0.4)
	t.chain().tween_callback(flash.queue_free)
	t.tween_callback(ring.queue_free)
	_shake(float(anim["smash_shake_px"]), 0.22)
	Haptics.buzz("smash", lay.L)
	Audio.play_sfx("smash")


## 비상 부적이 터진 줄 옆에 무슨 일인지 글자로: 이 판의 첫 번째는 설명을 길게, 그 뒤는 짧게.
var _emergency_count := 0
var emergency_note: Label   # 마지막으로 띄운 글자(테스트용)


func _emergency_note(row: int) -> void:
	var em: Dictionary = lay.L["emergency_mark"]
	_emergency_count += 1
	var text: String = em["text_first"] if _emergency_count == 1 else em["text_again"]
	var l := UiStyle.label(text, int(em["text_size"]), Color.WHITE, 10)
	l.add_theme_color_override("font_outline_color", Color(0.35, 0.05, 0.03))
	var g := lay.grid_rect()
	l.position = Vector2(g.position.x + 16.0, lay.row_center_y(row) - l.get_minimum_size().y * 0.5)
	l.size = l.get_minimum_size()
	l.pivot_offset = Vector2(0, l.size.y * 0.5)
	l.scale = Vector2(0.7, 0.7)
	_fx.add_child(l)
	emergency_note = l
	var sec := float(em["text_sec"])
	var t := create_tween().set_parallel()
	t.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "position:y", l.position.y - 24.0, sec).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, sec * 0.3).set_delay(sec * 0.7)
	t.chain().tween_callback(l.queue_free)


func _on_emergency_fired(row: int) -> void:
	# 중요 사건: 비상 부적이 터지며 줄 전체를 한 번 훑는다.
	var mark := _emergency_marks[row]
	var t := create_tween()
	t.tween_property(mark, "scale", Vector2(1.5, 1.5), 0.12).set_ease(Tween.EASE_OUT)
	t.tween_property(mark, "scale", Vector2.ONE, 0.2)
	var em: Dictionary = lay.L["emergency_mark"]
	t.parallel().tween_property(mark, "modulate", Color(Color.html(em["used_tint"]), float(em["used_alpha"])), 0.2)  # 쓴 비상 부적: 흐리게 남김
	_emergency_note(row)
	var sweep := ColorRect.new()
	sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sweep.color = Color(1.0, 0.9, 0.5, 0.75)
	var w := lay.wall_rect()
	sweep.position = Vector2(w.position.x, lay.grid_top() + row * lay.cell)
	sweep.size = Vector2(lay.grid_rect().end.x - w.position.x + float(lay.L["spawn_zone_px"]), lay.cell)
	_fx.add_child(sweep)
	var s := create_tween()
	s.tween_property(sweep, "color:a", 0.0, 0.45)
	s.tween_callback(sweep.queue_free)
	_shake(10.0, 0.25)
	Haptics.buzz("emergency", lay.L)
	Audio.play_sfx("emergency")


func _on_battle_ended(_won: bool, _row: int) -> void:
	queue_redraw()


## 보스 등장(중요 사건): 화면이 보스 쪽으로 살짝 당겨졌다 돌아옴.
func _camera_punch(target: Vector2) -> void:
	if camera == null:
		return
	var anim: Dictionary = lay.L["anim"]
	var home := camera.position
	var z := float(anim["boss_zoom"])
	# 확대해도 화면 밖이 드러나지 않게, 가운데에서 보스 쪽으로 조금만 이동
	var toward := home.lerp(target, 0.35)
	var t := create_tween()
	t.set_parallel()
	t.tween_property(camera, "zoom", Vector2(z, z), anim["boss_zoom_in_sec"]).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(camera, "position", toward, anim["boss_zoom_in_sec"]).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.chain().tween_interval(anim["boss_zoom_hold_sec"])
	t.chain().set_parallel()
	t.tween_property(camera, "zoom", Vector2.ONE, anim["boss_zoom_out_sec"]).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	t.tween_property(camera, "position", home, anim["boss_zoom_out_sec"]).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _shake(strength: float, duration: float) -> void:
	var t := create_tween()
	var n := 6
	for i in n:
		var k := 1.0 - float(i) / n
		t.tween_property(self, "position", Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k, duration / n)
	t.tween_property(self, "position", Vector2.ZERO, duration / n)
