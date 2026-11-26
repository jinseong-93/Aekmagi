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
var _selected_card := ""
var _bg_texture: Texture2D
var _wall_texture: Texture2D   # 돌담 그림(layout scene.stone_wall.texture). 없으면 코드로 돌을 그림
## 판 화면 배경 조각(2026-11-25 사용자: "위쪽 풍경대신에 왼쪽과 오른쪽 으로 구분하는거지" → "이 방향으로 가자"):
## 마당에 yards.<마당>.battle이 있으면 통그림 대신 바닥(+뒷담 띠) · 왼쪽 담 · 오른쪽 입구를 따로 그린다. 그림이 없으면 통그림.
var layers: Dictionary = {}   # yard["battle"](조각 그림이 다 있을 때만)
var _floor_texture: Texture2D
var _gate_texture: Texture2D
## 대문 연출(2026-11-25 사용자: "대문 연출 진행해줘"): 큰 웨이브 경고에 문이 덜컹이고 안개가 몰려나오며, 잡귀가 나올 때 문 앞에 안개가 훅.
## 그리기만 하고 판정과 무관. 조각 배경(입구 그림)이 있는 마당만.
var gate_sprite: Sprite2D   # 오른쪽 입구(덜컹일 때 움직임). 없으면 null
var gate_rest := Vector2.ZERO
var gate_surge: Node2D   # 큰 웨이브 때 짙어지는 안개(평소엔 투명)
var _puff_tex: GradientTexture2D
var lane_warning: LaneWarningView   # 줄 위험 경고(바닥 띠라 캐릭터보다 뒤)

const BG_PATH := "res://assets/bg/yard_folk.png"   # 민속촌 마당(2026-11-08). 원본 art_raw/bg/yard_folk.png — 메뉴 화면들의 배경
var yard: Dictionary   # 이 판의 마당(data/layout.json yards — 스테이지의 yard, 없으면 folk)


## 스테이지의 마당 설정(배경 그림·문 위치). 마당 2(2026-11-09)부터 스테이지마다 다름.
static func yard_of(stage: Dictionary, L: Dictionary) -> Dictionary:
	return L["yards"].get(str(stage.get("yard", "folk")), L["yards"]["folk"])


static func yard_bg_path(y: Dictionary) -> String:
	return "res://assets/bg/%s.png" % y["bg"]


func setup(battle: BattleSim, layout: BattleLayout) -> void:
	sim = battle
	lay = layout
	_units = Node2D.new()
	_units.y_sort_enabled = true
	_shots = Node2D.new()
	_drops = Node2D.new()
	_fx = Node2D.new()
	yard = yard_of(sim.stage, lay.L)
	if ResourceLoader.exists(yard_bg_path(yard)):
		_bg_texture = load(yard_bg_path(yard))
	var wall_path: String = lay.L["scene"]["stone_wall"].get("texture", "")
	var b: Dictionary = yard.get("battle", {})
	if not b.is_empty() and ResourceLoader.exists(b["floor"]) and ResourceLoader.exists(b["gate"]) and ResourceLoader.exists(b["wall"]):
		layers = b
		_floor_texture = load(b["floor"])
		_gate_texture = load(b["gate"])
		wall_path = b["wall"]   # 마당의 담(돌담 기본 그림 대신)
	if wall_path != "" and ResourceLoader.exists(wall_path):
		_wall_texture = load(wall_path)
	if not layers.is_empty():
		_build_gate()   # 입구 그림은 노드로(덜컹 연출) — 안개보다 뒤
	_build_gate_mist()   # 캐릭터보다 뒤
	if not layers.is_empty():
		_build_bar_shadow()   # 입구 위까지 덮도록 입구 다음에
	# 마당의 공기(먼지·낙엽·반딧불): 칸 위를 천천히 떠다님, 캐릭터보다 뒤
	var air := AmbientView.new()
	air.name = "Ambient"
	var g := lay.grid_rect()
	air.setup(yard.get("ambient", []), Rect2(g.position - Vector2(0, lay.cell * 0.6), g.size + Vector2(float(lay.L["spawn_zone_px"]), lay.cell * 0.6)))
	add_child(air)
	lane_warning = LaneWarningView.new()
	lane_warning.setup(sim, lay)
	add_child(lane_warning)
	for n in [_units, _shots, _drops, _fx]:
		add_child(n)

	sim.guardian_placed.connect(_on_guardian_placed)
	sim.guardian_hit.connect(_on_guardian_hit)
	sim.guardian_died.connect(func(g): _on_guardian_died(g, "shatter"))    # 부서짐: 파편 + 약한 흔들림
	sim.guardian_removed.connect(func(g): _on_guardian_died(g, "dust"))    # 거두기: 가벼운 먼지
	sim.guardian_spent.connect(func(g): _on_guardian_died(g, "fade"))      # 능력을 다 쓰고 떠남
	sim.guardian_died.connect(func(_g): Audio.play_sfx("guardian_die"))   # 소리는 부서질 때만
	sim.smash_windup_started.connect(_on_smash_windup)
	sim.smashed.connect(_on_smashed)
	sim.spirit_spawned.connect(_on_spirit_spawned)
	sim.big_wave_warning.connect(_on_big_wave_gate)
	sim.spirit_hit.connect(_on_spirit_hit)
	sim.spirit_died.connect(_on_spirit_died)
	sim.spirit_died.connect(func(_s): Audio.play_sfx("spirit_die"))   # 분열(spirit_split)은 따로 split 소리
	sim.projectile_fired.connect(_on_projectile_fired)
	sim.projectile_removed.connect(_on_projectile_removed)
	sim.drop_spawned.connect(_on_drop_spawned)
	sim.drop_removed.connect(_on_drop_removed)
	sim.amakki_used.connect(_on_amakki_used)
	sim.puddle_changed.connect(func(_r, _c, _on): queue_redraw())
	sim.spirit_split.connect(_on_spirit_died)   # 분열해 사라질 때도 흩어지는 연출
	sim.spirit_split.connect(_on_spirit_split)
	sim.battle_ended.connect(_on_battle_ended)
	# 마당 2 능력 연출(2026-11-09)
	sim.thorns_pricked.connect(func(_g, sp): _impact(_spirit_pos(sp), Color.html(lay.L["yard2_fx"]["thorn_color"])))
	sim.spirit_stunned.connect(_on_spirit_stunned)
	sim.salt_thrown.connect(_on_salt_thrown)
	sim.talisman_stolen.connect(_on_talisman_stolen)
	sim.spirit_hopped.connect(_on_spirit_hopped)
	# 마당 3(2026-11-26)
	sim.spirit_revealed.connect(_on_spirit_revealed)
	sim.fire_breathed.connect(_on_fire_breathed)
	sim.mirror_scared.connect(func(sp, _g, _sec): _float_text(sp.row, sp.x, lay.L["yard3_fx"]["scare_text"], lay.L["yard3_fx"]["scare_color"], ""))   # 소리는 아래 "scare"(겹치지 않게)
	sim.guardian_sick_changed.connect(_on_guardian_sick)
	sim.ward_repelled.connect(func(g, _sp): _float_text(g.row, g.center_x(), lay.L["yard3_fx"]["ward_text"], lay.L["yard3_fx"]["ward_color"], ""))   # 소리는 아래 "ward"
	sim.heads_shed.connect(_on_heads_shed)
	# 마당 2·3 사건 소리(2026-11-26 — 그림 연출만 있고 소리가 없었음). 자주 나는 것은 audio.json 최소 간격이 거름
	sim.thorns_pricked.connect(func(_g, _sp): Audio.play_sfx("thorn"))
	sim.spirit_stunned.connect(func(_sp, _sec): Audio.play_sfx("count"))
	sim.salt_thrown.connect(func(_g, _r): Audio.play_sfx("salt"))
	sim.talisman_stolen.connect(func(_sp, _a, _c): Audio.play_sfx("steal"))
	sim.spirit_hopped.connect(func(_sp, _r): Audio.play_sfx("lane_hop"))
	sim.spirit_revealed.connect(func(_sp): Audio.play_sfx("reveal"))
	sim.fire_breathed.connect(func(_sp, _g): Audio.play_sfx("fire_breath"))
	sim.mirror_scared.connect(func(_sp, _g, _sec): Audio.play_sfx("scare"))
	sim.guardian_sick_changed.connect(func(_g, sick): if sick: Audio.play_sfx("sick"))
	sim.ward_repelled.connect(func(_g, _sp): Audio.play_sfx("ward"))
	sim.heads_shed.connect(func(_sp, _h): Audio.play_sfx("heads_shed"))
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
	if not layers.is_empty():
		for part in floor_parts(_floor_texture.get_size(), vp, lay.grid_top(), float(lay.L["card_bar_px"]), layers):
			draw_texture_rect_region(_floor_texture, part[1], part[0])
	elif _bg_texture != null:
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
			if _selected_card == UiStyle.AMAKKI_TOOL:
				var lane_a := float(lay.L["amakki"]["lane_alpha"])
				fill = Color(UiStyle.GOLD, lane_a * (1.6 if _row_has_spirit(r) else 0.6))
			elif _selected_card == UiStyle.REMOVE_TOOL:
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
	# 담장: 돌담(둥근 돌을 엇갈려 쌓고 위에 짚 이엉) + 마당 쪽 그림자
	var w := lay.wall_rect()
	_draw_stone_wall(stone_wall_rect(lay, not layers.is_empty()), sc["stone_wall"])
	# 패배한 줄 강조
	if sim.result == BattleSim.Result.LOST and sim.breached_row >= 0:
		var lane := Rect2(w.position.x, lay.grid_top() + sim.breached_row * lay.cell, g.end.x - w.position.x, lay.cell)
		draw_rect(lane, Color(UiStyle.DANGER, 0.28))
		draw_rect(lane, UiStyle.DANGER, false, 6.0)


## 돌담이 차지하는 곳: 담장 칸 폭, 첫 줄보다 조금 위(풍경 띠로 솟음)부터 화면 아래까지.
## 조각 배경(full)이면 카드바 바로 아래부터 — 뒷담 띠를 덮어 모서리를 담이 차지한다(짚 이엉 머리 없음).
static func stone_wall_rect(layout: BattleLayout, full: bool = false) -> Rect2:
	var w := layout.wall_rect()
	var top := float(layout.L["card_bar_px"]) if full else w.position.y - float(layout.L["scene"]["stone_wall"]["top_rise_px"])
	return Rect2(w.position.x, top, w.size.x, layout.viewport_size.y - top)


## 바닥 그림(위쪽에 뒷담 띠)을 나눠 그릴 조각들: [[그림 속 영역, 화면 영역], …]. 2026-11-25
## - 뒷담 띠(그림 위 ~ foot_frac): 첫 줄 바로 위 band_px 높이에(세로가 긴 화면에선 카드바 바로 밑) — 위아래로 눌러 카드바 바로 아래에 초가까지 보이게
##   (사용자: 왼쪽 위 모서리 "먼가 어색해보여" → 뒷담도 같은 초가 돌담으로, 초가가 카드바에 안 가리게)
## - 바닥(foot_frac ~ 아래): 첫 줄 위 ~ 화면 아래. 무늬 없는 흙이라 늘려도 티가 안 남
## - 그 위(세로가 긴 화면): 그림 맨 위 하늘 한 줄을 늘려 채움
## 가로는 그림 왼쪽 use_frac만 씀(오른쪽 끝 워터마크 빼기).
static func floor_parts(tex_size: Vector2, vp: Vector2, grid_top: float, bar_px: float, b: Dictionary) -> Array:
	var foot := tex_size.y * float(b["floor_foot_frac"])
	var w := tex_size.x * float(b["floor_use_frac"])
	# 세로가 긴 화면(아이패드)에선 칸이 아래로 내려가도 뒷담은 카드바 바로 밑에 두고, 그 사이는 바닥으로 채움(하늘 덩어리 방지)
	var band_top := minf(grid_top - float(b["floor_band_px"]), bar_px - float(b["floor_band_under_bar_px"]))
	var band_end := band_top + float(b["floor_band_px"])
	var parts := [
		[Rect2(0, 0, w, foot), Rect2(0, band_top, vp.x, band_end - band_top)],
		[Rect2(0, foot, w, tex_size.y - foot), Rect2(0, band_end, vp.x, vp.y - band_end)],
	]
	if band_top > 0.0:
		parts.append([Rect2(0, 0, w, 2), Rect2(0, 0, vp.x, band_top)])
	return parts


## 오른쪽 입구 그림을 놓을 자리: 카드바 바로 아래부터 화면 아래까지, 오른쪽 끝에 붙임.
## 그림 아래 끝(overhang_frac)은 화면 밖으로 내린다(워터마크 가림). 세로가 긴 화면에선 그림이 커져 문짝 끝(그림 폭 × door_frac)이
## 칸에 닿으므로, 그만큼 오른쪽으로 밀어 담 일부를 화면 밖으로 보낸다. 2026-11-25
static func gate_rect(tex_size: Vector2, vp: Vector2, top: float, overhang_frac: float, grid_end_x: float, door_frac: float) -> Rect2:
	var h := (vp.y - top) / (1.0 - overhang_frac)
	var w := tex_size.x * h / tex_size.y
	return Rect2(maxf(vp.x - w, grid_end_x - w * door_frac), top, w, h)


func _gate_rect() -> Rect2:
	return gate_rect(_gate_texture.get_size(), lay.viewport_size, float(lay.L["card_bar_px"]), float(layers["gate_overhang_frac"]),
		lay.grid_rect().end.x, float(layers["gate_door_frac"]))


## 돌 배치(화면 전용, 늘 같은 모양): 줄마다 반 개씩 엇갈리고 폭은 정해진 범위에서 고르게 섞음.
## 돌려주는 값: [Rect2 돌 영역, 색 번호] 목록. 그리기와 테스트가 같이 씀.
const MIN_STONE_SLIVER_PX := 18.0


static func stone_layout(rect: Rect2, cfg: Dictionary) -> Array:
	var out := []
	var row_h := float(cfg["row_px"])
	var lo := float(cfg["stone_min_px"])
	var hi := float(cfg["stone_max_px"])
	var n_colors: int = cfg["stones"].size()
	var y := rect.position.y + float(cfg["cap_px"]) * 0.6
	var row := 0
	var h := 7
	while y < rect.end.y:
		var x := rect.position.x - (hi * 0.5 if row % 2 == 1 else 0.0)
		while x < rect.end.x:
			h = (h * 1103515245 + 12345) & 0x7fffffff   # 고정 수열(게임 RNG 아님)
			var wpx := lo + (hi - lo) * float(h % 1000) / 999.0
			# 돌마다 높이·위아래 위치를 조금씩 달리해 줄이 너무 반듯하지 않게
			var hpx := row_h * (0.82 + 0.18 * float((h / 1000) % 100) / 99.0)
			var dy := (row_h - hpx) * float((h / 100000) % 100) / 99.0
			var r := Rect2(x, y + dy, wpx, hpx).intersection(rect)
			if r.size.x > MIN_STONE_SLIVER_PX:   # 가장자리 가는 조각은 빼고 흙이 보이게
				out.append([r, h % n_colors])
			x += wpx
		y += row_h
		row += 1
	return out


func _draw_stone_wall(rect: Rect2, cfg: Dictionary) -> void:
	var outline := Color.html(cfg["outline"])
	# 마당 쪽 그림자(담 오른쪽으로 옅게)
	var sh := float(cfg["shadow_px"])
	var sa := float(cfg["shadow_alpha"])
	draw_polygon(PackedVector2Array([Vector2(rect.end.x, rect.position.y), Vector2(rect.end.x + sh, rect.position.y),
		Vector2(rect.end.x + sh, rect.end.y), Vector2(rect.end.x, rect.end.y)]),
		PackedColorArray([Color(0, 0, 0, sa), Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0, 0, sa)]))
	draw_rect(rect, Color.html(cfg["mortar"]))   # 돌 사이 흙
	if _wall_texture:
		# 돌담 그림(2026-11-10 사용자: "B 하나씩 진행하자" ⑤): 담 폭에 맞춰 위아래로 되풀이. 짚 이엉·그림자는 그대로.
		for r in wall_tiles(rect, _wall_texture.get_size()):
			draw_texture_rect(_wall_texture, r, false)
	else:
		_draw_code_stones(rect, cfg, outline)
	if layers.is_empty():
		_draw_wall_cap(rect, cfg, outline)   # 조각 배경의 담은 카드바 밑까지 이어져 머리(이엉)가 없음


## 돌담 그림을 담 폭에 맞춰 위에서부터 화면 아래까지 이어 놓을 칸들(마지막 칸은 화면 밖으로 넘쳐도 됨).
static func wall_tiles(rect: Rect2, tex_size: Vector2) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var th := tex_size.y * rect.size.x / tex_size.x
	var y := rect.position.y
	while y < rect.end.y:
		out.append(Rect2(rect.position.x, y, rect.size.x, th))
		y += th
	return out


func _draw_code_stones(rect: Rect2, cfg: Dictionary, outline: Color) -> void:
	var stones: Array = cfg["stones"]
	for st in stone_layout(rect, cfg):
		var r: Rect2 = st[0]
		var c := Color.html(stones[st[1]])
		var box := StyleBoxFlat.new()
		box.bg_color = c
		box.border_color = outline
		box.set_border_width_all(2)
		box.set_corner_radius_all(int(minf(r.size.x, r.size.y) * 0.45))
		box.shadow_color = Color(0, 0, 0, 0)
		draw_style_box(box, r.grow(-2.0))
		# 아래쪽 그늘·위쪽 빛 한 줄씩(둥글게 보이게)
		draw_line(Vector2(r.position.x + r.size.x * 0.25, r.end.y - 6), Vector2(r.end.x - r.size.x * 0.25, r.end.y - 6), Color(c.darkened(0.25), 0.9), 3.0)
		draw_line(Vector2(r.position.x + r.size.x * 0.3, r.position.y + 7), Vector2(r.end.x - r.size.x * 0.35, r.position.y + 7), Color(c.lightened(0.25), 0.8), 2.0)


func _draw_wall_cap(rect: Rect2, cfg: Dictionary, outline: Color) -> void:
	# 위에 덮은 짚 이엉: 둥근 덩어리 + 짚 결
	var cap_h := float(cfg["cap_px"])
	var cap := Rect2(rect.position.x - 6, rect.position.y - cap_h * 0.4, rect.size.x + 12, cap_h)
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color.html(cfg["cap"])
	cb.border_color = outline
	cb.set_border_width_all(2)
	cb.set_corner_radius_all(int(cap_h * 0.5))
	draw_style_box(cb, cap)
	# 이엉 아랫단(조금 어둡게)으로 두께감
	var lower := StyleBoxFlat.new()
	lower.bg_color = Color.html(cfg["cap"]).darkened(0.18)
	lower.set_corner_radius_all(int(cap_h * 0.3))
	draw_style_box(lower, Rect2(cap.position.x + 4, cap.end.y - cap_h * 0.35, cap.size.x - 8, cap_h * 0.3))
	var dark := Color.html(cfg["cap_dark"])
	var i := 0
	var sx := cap.position.x + 10
	while sx < cap.end.x - 8:
		draw_line(Vector2(sx, cap.position.y + 6), Vector2(sx + 6, cap.end.y - 5), dark, 2.0)
		sx += 11 + (i % 3) * 3
		i += 1


## 배경 그림을 그릴 자리: 높이는 화면에 맞추고, 그림 속 대문 가운데(gate_frac)를 잡귀 등장 위치(spawn_px)에 맞춘다.
## 단 그림의 쓸 수 있는 부분(usable_frac — 오른쪽 끝 Gemini 워터마크 ✦ 제외)이 화면 가로를 다 덮도록 밀 수 있는 만큼만 민다.
## 그림 비율은 그대로 둔다: 가로가 모자라면 통째로 키우고, 넘치는 아래쪽(빈 마당)이 잘린다(위쪽 풍경은 지킴).
static func bg_rect(tex_size: Vector2, vp: Vector2, spawn_px: float, gate_frac: float, usable_frac: float = 1.0) -> Rect2:
	var s := maxf(vp.y / tex_size.y, vp.x / (tex_size.x * usable_frac))
	var size := tex_size * s
	var x := minf(maxf(spawn_px - gate_frac * size.x, vp.x - size.x * usable_frac), 0.0)   # 왼쪽이 비는 것이 가장 나쁨 → 0을 마지막에
	return Rect2(x, 0, size.x, size.y)


func _bg_rect() -> Rect2:
	return bg_rect(_bg_texture.get_size(), lay.viewport_size, lay.x_to_px(float(sim.balance["lane"]["spawn_x_cells"])),
		float(yard["gate_frac"]), float(yard["usable_frac"]))


func _build_gate() -> void:
	var r := _gate_rect()
	gate_sprite = Sprite2D.new()
	gate_sprite.name = "Gate"
	gate_sprite.centered = false
	gate_sprite.texture = _gate_texture
	gate_sprite.position = r.position
	gate_sprite.scale = r.size / _gate_texture.get_size()
	gate_rest = r.position
	add_child(gate_sprite)


## 카드바 아래 그림자: 담·입구·뒷담 띠가 카드바 밑으로 들어가 보이게(조각 배경일 때)
func _build_bar_shadow() -> void:
	var vp := lay.viewport_size
	var top := float(lay.L["card_bar_px"])
	var sh := float(layers["bar_shadow_px"])
	var dark := Color(0, 0, 0, float(layers["bar_shadow_alpha"]))
	var p := Polygon2D.new()
	p.name = "BarShadow"
	p.polygon = PackedVector2Array([Vector2(0, top), Vector2(vp.x, top), Vector2(vp.x, top + sh), Vector2(0, top + sh)])
	p.vertex_colors = PackedColorArray([dark, dark, Color(dark, 0.0), Color(dark, 0.0)])
	add_child(p)


## 큰 웨이브 경고: 문이 덜컹(좌우로 잦아들며 흔들리다 제자리) + 짙은 안개가 몰려나왔다 걷힘
func _on_big_wave_gate(_label: String) -> void:
	var fx: Dictionary = lay.L["scene"]["gate_fx"]
	if gate_sprite:
		var steps := int(fx["rattle_steps"])
		var dt := float(fx["rattle_sec"]) / float(steps + 1)
		var t := gate_sprite.create_tween()
		for i in steps:
			var amp := float(fx["rattle_px"]) * (1.0 - float(i) / steps)
			t.tween_property(gate_sprite, "position", gate_rest + Vector2(amp if i % 2 == 0 else -amp, 0), dt)
		t.tween_property(gate_sprite, "position", gate_rest, dt)
	if gate_surge:
		var m := gate_surge.create_tween()
		m.tween_property(gate_surge, "modulate:a", float(fx["surge_alpha"]), float(fx["surge_in_sec"]))
		m.tween_interval(float(fx["surge_hold_sec"]))
		m.tween_property(gate_surge, "modulate:a", 0.0, float(fx["surge_out_sec"]))


## 잡귀가 나올 때 그 자리에 안개가 훅 퍼졌다 사라짐(일반 사건이라 흔들림 없이 작게)
func _gate_puff(pos: Vector2) -> void:
	var fx: Dictionary = lay.L["scene"]["gate_fx"]
	if _puff_tex == null:
		var grad := Gradient.new()
		grad.set_color(0, Color(1, 1, 1, 1))
		grad.set_color(1, Color(1, 1, 1, 0))
		_puff_tex = GradientTexture2D.new()
		_puff_tex.gradient = grad
		_puff_tex.fill = GradientTexture2D.FILL_RADIAL
		_puff_tex.fill_from = Vector2(0.5, 0.5)
		_puff_tex.fill_to = Vector2(0.5, 0.0)
		_puff_tex.width = 64
		_puff_tex.height = 64
	var p := Sprite2D.new()
	p.name = "GatePuff"
	p.texture = _puff_tex
	p.position = pos
	var size := float(fx["puff_px"]) / 64.0
	p.scale = Vector2(size * 0.5, size * 0.3)
	p.modulate = Color(Color.html(fx["puff_color"]), float(fx["puff_alpha"]))
	add_child(p)
	move_child(p, _units.get_index())   # 잡귀 뒤에서 퍼지게
	var t := p.create_tween().set_parallel()
	t.tween_property(p, "scale", Vector2(size * 1.2, size * 0.6), float(fx["puff_sec"])).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	t.tween_property(p, "modulate:a", 0.0, float(fx["puff_sec"]))
	t.chain().tween_callback(p.queue_free)


## 문 앞 보라 안개: 그림 속 문 가운데에서 왼쪽으로 옅어지며 마당 몇 칸까지 흘러듦. 잡귀가 어디서 오는지 보이게.
## 가만히 있지 않고 천천히 숨쉬듯 짙어졌다 옅어짐. 그리기만 하고 판정과 무관.
func _build_gate_mist() -> void:
	var cfg: Dictionary = lay.L["scene"]["gate_mist"]
	var gate_x := lay.x_to_px(float(sim.balance["lane"]["spawn_x_cells"]))
	if not layers.is_empty():
		var gr := _gate_rect()
		gate_x = gr.position.x + gr.size.x * float(layers["gate_mist_frac"])   # 열린 문 사이
	elif _bg_texture != null:
		var r := _bg_rect()
		gate_x = r.position.x + r.size.x * float(yard["gate_frac"])
	var g := lay.grid_rect()
	var top := g.position.y - float(cfg["rise_px"])
	var x0 := gate_x - float(cfg["reach_px"])
	var vp := lay.viewport_size
	var c := Color(Color.html(cfg["color"]), float(cfg["alpha"]))
	var clear := Color(c, 0.0)
	if not layers.is_empty():
		_build_soft_mists(gate_x, c, cfg)
		return
	var mist := Polygon2D.new()
	mist.name = "GateMist"
	# 왼쪽(투명) → 문(짙음) → 오른쪽 끝(짙음). 위·아래 가장자리는 조금 옅게
	mist.polygon = PackedVector2Array([Vector2(x0, top), Vector2(gate_x, top), Vector2(vp.x, top),
		Vector2(vp.x, g.end.y), Vector2(gate_x, g.end.y), Vector2(x0, g.end.y)])
	var edge := Color(c, c.a * 0.55)
	mist.vertex_colors = PackedColorArray([clear, edge, edge, edge, c, clear])
	add_child(mist)
	_breathe(mist, cfg)


func _breathe(mist: CanvasItem, cfg: Dictionary) -> void:
	var t := mist.create_tween().set_loops()
	var half := float(cfg["breath_sec"]) * 0.5
	t.tween_property(mist, "modulate:a", float(cfg["breath_min"]), half).set_trans(Tween.TRANS_SINE)
	t.tween_property(mist, "modulate:a", 1.0, half).set_trans(Tween.TRANS_SINE)


## 조각 배경(입구 그림)의 안개: 가장자리가 없는 부드러운 타원(오른쪽 끝 가운데가 가장 짙음)으로, 카드바 밑~화면 아래를 덮는다.
## 바닥이 밝은 흙이라 띠 모양 안개의 가로 경계선이 보였음(2026-11-25 대문 연출 화면 확인). 평소 안개 + 큰 웨이브 때 짙은 안개.
func _build_soft_mists(gate_x: float, c: Color, cfg: Dictionary) -> void:
	var vp := lay.viewport_size
	var top := float(lay.L["card_bar_px"])
	var mist := _soft_mist("GateMist", gate_x - float(cfg["reach_px"]), top, c)
	add_child(mist)
	_breathe(mist, cfg)
	gate_surge = _soft_mist("GateSurge", gate_x - float(cfg["reach_px"]) * 2.2, top, Color(c, 1.0))
	gate_surge.modulate.a = 0.0
	add_child(gate_surge)


func _soft_mist(node_name: String, x_left: float, top: float, c: Color) -> Sprite2D:
	var vp := lay.viewport_size
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([c, Color(c, c.a * 0.75), Color(c, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(1.0, 0.55)
	tex.fill_to = Vector2(0.0, 0.55)
	tex.width = 128
	tex.height = 128
	var sp := Sprite2D.new()
	sp.name = node_name
	sp.texture = tex
	sp.centered = false
	sp.position = Vector2(x_left, top)
	sp.scale = Vector2((vp.x - x_left) / 128.0, (vp.y - top) / 128.0)
	return sp


## 칸마다 고정된 -1~1 값(같은 칸은 항상 같음 — 화면용이라 시뮬레이션 RNG를 쓰지 않음).
static func stone_jitter(r: int, c: int) -> float:
	return float((r * 7 + c * 13 + r * c * 5) % 9) / 4.0 - 1.0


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
			var feet_y := lay.row_feet_y(s.row)
			if _row_hops.has(s.uid):   # 옆 줄로 옮기는 중(이무기): 앞 줄에서 작은 포물선으로
				var h: Array = _row_hops[s.uid]
				var k := clampf((Time.get_ticks_msec() / 1000.0 - h[1]) / float(lay.L["yard2_fx"]["hop_sec"]), 0.0, 1.0)
				feet_y = lerpf(h[0], feet_y, k) - sin(PI * k) * float(lay.L["yard2_fx"]["hop_arc_px"])
				if k >= 1.0:
					_row_hops.erase(s.uid)
			v.position = Vector2(lay.x_to_px(sx), feet_y - hop)
			v.set_tint(slow_tint if s.slow_factor < 1.0 else Color.WHITE)
			if s.hidden:
				v.modulate.a = minf(v.modulate.a, float(lay.L["yard3_fx"]["hidden_alpha"]))   # 둔갑 중(구미호): 흐릿하게
			v.scale = Vector2.ONE * spirit_visual_scale(float(display_scale.get(s.def_id, 1.0)), s.size_factor, lay.L, lay.cell)
			if s.attacking:
				v.bite(s.slow_factor)   # 막혀서 무는 중: 간격 두고 덥석(감속되면 느리게)
	for p in sim.projectiles:
		var v: Node2D = _views.get(p.uid)
		if v:
			v.position = Vector2(lay.x_to_px(lerpf(p.prev_x, p.x, alpha)), lay.row_center_y(p.row) - lay.cell * 0.12)
	var now := sim.time_sec + alpha * sim.dt
	for d in sim.drops:
		var v: Node2D = _views.get(d.uid)
		if v:
			v.position = _drop_pos(d, now)
			# 사라지기 drop_warn_sec(게임 시간) 전부터 깜빡임 — 줍기에 충분한 시간을 두고 알림
			# (2026-11-13 "게임이 불친절하다": 전엔 2초 전부터라 실제로는 1초 남짓이었음)
			v.modulate.a = drop_alpha(d.expire_time - now, now, float(lay.L["drop_warn_sec"]))


## 잡귀 화면 크기: 그림별 기본 배율 × (커진 만큼의 일부만) — 그리고 키가 줄 높이의 몇 배를 넘지 않게.
## 그슨대가 2배까지 커지면 줄 두 개를 덮어 어느 줄 적인지 헷갈렸음(2026-11-08). 판정상 크기(체력·공격)는 그대로.
static func spirit_visual_scale(display: float, size_factor: float, L: Dictionary, cell: float) -> float:
	var grown := display * (1.0 + (size_factor - 1.0) * float(L["spirit_growth_visual_ratio"]))
	var cap := float(L["spirit_max_height_cells"]) * cell / float(L["unit_box_px"])
	return minf(grown, cap)


## 부적의 투명도: 남은 시간이 warn_sec보다 많으면 또렷, 그 아래면 깜빡임(완전히 사라지진 않음).
static func drop_alpha(left: float, now: float, warn_sec: float) -> float:
	return 1.0 if left > warn_sec else 0.35 + 0.65 * absf(sin(now * 9.0))


func _drop_pos(d: BattleSim.Drop, now: float) -> Vector2:
	# 부적 걸개가 만든 부적: 걸개 옆에서 톡 튀어 오름
	var land := Vector2(lay.x_to_px(d.x), lay.row_center_y(d.row) + lay.cell * 0.18) + Vector2(lay.cell * 0.22, -lay.cell * 0.25)
	var k := clampf((now - d.spawn_time) / 0.3, 0.0, 1.0)
	return land + Vector2(0, -40.0 * sin(k * PI))


## 화면 위치에서 가장 가까운 부적 uid (없으면 -1). 입력 매핑용.
func _row_has_spirit(row: int) -> bool:
	for s in sim.spirits:
		if s.row == row:
			return true
	return false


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
	v.scale = Vector2.ONE * float(lay.L["guardian_display_scale"].get(g.def_id, 1.0))   # 옆으로 넓은 그림(드므)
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
	if gate_sprite:
		_gate_puff(v.position - Vector2(0, lay.cell * 0.3))
	_views[s.uid] = v


var _last_hp := {}   # uid → 마지막으로 본 체력(피해 크기 = 차이 → 피격 세기)


## 피격 세기: 피해 / hit_ref_damage를 min~max로. 커지는 잡귀(그슨대)처럼 체력이 늘어난 경우는 0 → 최소.
static func hit_strength(damage: float, anim: Dictionary) -> float:
	return clampf(damage / float(anim["hit_ref_damage"]), float(anim["hit_strength_min"]), float(anim["hit_strength_max"]))


func _on_spirit_hit(s: BattleSim.Spirit) -> void:
	var v: UnitView = _views.get(s.uid)
	Audio.play_sfx("hit")
	var dmg := maxf(float(_last_hp.get(s.uid, s.max_hp)) - s.hp, 0.0)
	_last_hp[s.uid] = s.hp
	if v:
		v.hit(hit_strength(dmg, lay.L["anim"]))
		v.show_hp(s.hp / s.max_hp)


func _on_spirit_died(s: BattleSim.Spirit) -> void:
	var v: UnitView = _views.get(s.uid)
	_views.erase(s.uid)
	_last_hp.erase(s.uid)
	if v:
		v.dissolve()


func _on_projectile_fired(p: BattleSim.Projectile) -> void:
	Audio.play_sfx("shoot_light" if p.effects.has("slow_factor") else "shoot")
	var v := ProjectileView.new()
	v.size_px = float(lay.L["projectile_size_px"])
	v.tail = true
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
		if p.hit:  # 일반 사건: 맞은 자리에 작은 불꽃 + 튀는 불티(흔들림 없음)
			_impact(Vector2(lay.x_to_px(p.x), v.position.y), v.color)
			_sparks(Vector2(lay.x_to_px(p.x), v.position.y), v.color)
		v.queue_free()


## 맞은 자리에서 불티 몇 개가 투사체 반대쪽(오른쪽 위·아래)으로 튐 — 맞은 힘이 보이게(2026-11-09 손맛).
func _sparks(pos: Vector2, color: Color) -> void:
	var anim: Dictionary = lay.L["anim"]
	var n := int(anim["spark_count"])
	var sec := float(anim["spark_sec"])
	var dist := float(anim["spark_dist_px"])
	for i in n:
		var sp := ColorRect.new()
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sp.color = color.lightened(0.35)
		var px := float(anim["spark_px"])
		sp.size = Vector2(px * 2.4, px * 0.4)   # 가늘고 긴 불티(붓으로 튄 자국처럼)
		sp.pivot_offset = sp.size * 0.5
		sp.position = pos - sp.size * 0.5
		_fx.add_child(sp)
		var a := lerpf(-0.9, 0.9, float(i) / maxf(n - 1, 1)) + stone_jitter(i, int(pos.x)) * 0.25   # 오른쪽 부채꼴(화면용 고정 흔들림)
		var to := sp.position + Vector2(cos(a), sin(a)) * dist
		sp.rotation = a
		var t := create_tween().set_parallel()
		t.tween_property(sp, "position", to, sec).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(sp, "scale", Vector2(0.3, 0.3), sec)
		t.tween_property(sp, "modulate:a", 0.0, sec).set_delay(sec * 0.4)
		t.chain().tween_callback(sp.queue_free)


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


## 액막이(중요 사건): 고른 줄을 금빛이 한 번 훑고, 줄 가운데에 "액막이!" 글자가 크게 떴다 사라짐.
var amakki_note: Label   # 마지막으로 띄운 글자(테스트용)


func _on_amakki_used(row: int) -> void:
	var cfg: Dictionary = lay.L["amakki"]
	var sweep := ColorRect.new()
	sweep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sweep.color = Color(1.0, 0.9, 0.5, 0.75)
	var w := lay.wall_rect()
	sweep.position = Vector2(w.position.x, lay.grid_top() + row * lay.cell)
	sweep.size = Vector2(lay.viewport_size.x - w.position.x, lay.cell)
	_fx.add_child(sweep)
	var s := create_tween()
	s.tween_property(sweep, "color:a", 0.0, 0.45)
	s.tween_callback(sweep.queue_free)
	var l := UiStyle.label(cfg["text"], int(cfg["text_size"]), Color("#fff1d0"), 12)
	l.add_theme_color_override("font_outline_color", Color(0.45, 0.08, 0.04))
	l.size = l.get_minimum_size()
	l.position = Vector2(lay.grid_rect().get_center().x - l.size.x * 0.5, lay.row_center_y(row) - l.size.y * 0.5)
	l.pivot_offset = l.size * 0.5
	l.scale = Vector2(1.6, 1.6)
	_fx.add_child(l)
	amakki_note = l
	var sec := float(cfg["text_sec"])
	var t := create_tween().set_parallel()
	t.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, sec * 0.4).set_delay(sec * 0.6)
	t.chain().tween_callback(l.queue_free)
	_shake(10.0, 0.25)
	Haptics.buzz("emergency", lay.L)
	Audio.play_sfx("emergency")


var _row_hops := {}   # uid → [시작 발 y, 시작 시각(실제 초)]


func _spirit_pos(sp: BattleSim.Spirit) -> Vector2:
	return Vector2(lay.x_to_px(sp.x), lay.row_center_y(sp.row) - lay.cell * 0.1)


## 체: 잡귀 머리 위에 "하나, 둘, 셋…"이 멈춘 시간 동안 떠 있음.
func _on_spirit_stunned(sp: BattleSim.Spirit, sec: float) -> void:
	var fx: Dictionary = lay.L["yard2_fx"]
	var l := UiStyle.label(fx["count_text"], 24, Color.html(fx["count_color"]), 8)
	l.size = l.get_minimum_size()
	l.position = Vector2(lay.x_to_px(sp.x) - l.size.x * 0.5, lay.row_feet_y(sp.row) - lay.cell * 1.05)
	_fx.add_child(l)
	var real_sec := sec / float(sim.balance["game_speed"])
	var t := create_tween()
	t.tween_property(l, "position:y", l.position.y - 12.0, real_sec).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.3).set_delay(maxf(real_sec - 0.3, 0.0))
	t.tween_callback(l.queue_free)
	Audio.play_sfx("reject")


## 소금: 흰 알갱이가 앞(오른쪽)으로 흩어짐.
func _on_salt_thrown(g: BattleSim.Guardian, range_cells: float) -> void:
	var fx: Dictionary = lay.L["yard2_fx"]
	var from := Vector2(lay.x_to_px(g.center_x() + 0.2), lay.row_center_y(g.row) - lay.cell * 0.15)
	var sec := float(fx["salt_sec"])
	for i in int(fx["salt_grains"]):
		var grain := ColorRect.new()
		grain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grain.color = Color.html(fx["salt_color"])
		grain.size = Vector2(7, 7)
		grain.position = from
		_fx.add_child(grain)
		var k := float(i) / maxf(float(fx["salt_grains"]) - 1.0, 1.0)
		var to := from + Vector2(lay.cell * range_cells * (0.55 + 0.45 * k), lay.cell * (k - 0.5) * 0.7)
		var t := create_tween().set_parallel()
		t.tween_property(grain, "position", to, sec).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(grain, "modulate:a", 0.0, sec * 0.5).set_delay(sec * 0.5)
		t.chain().tween_callback(grain.queue_free)
	Audio.play_sfx("shoot_light")


## 야광귀: 훔친 만큼 붉은 글자.
func _on_talisman_stolen(sp: BattleSim.Spirit, amount: int, col: int) -> void:
	if amount <= 0:
		return
	var fx: Dictionary = lay.L["yard2_fx"]
	var r := lay.cell_rect(sp.row, col)
	var l := UiStyle.label(fx["steal_text"] % amount, 30, Color.html(fx["steal_color"]), 8)
	l.size = l.get_minimum_size()
	l.position = Vector2(r.get_center().x - l.size.x * 0.5, r.position.y)
	_fx.add_child(l)
	var t := create_tween().set_parallel()
	t.tween_property(l, "position:y", l.position.y - 40.0, 0.9).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.5)
	t.chain().tween_callback(l.queue_free)
	Audio.play_sfx("reject")


# --- 마당 3(2026-11-26) 연출 — 그리기만 ---

## 글자가 떠올랐다 사라짐(놀람·물러가라 등).
func _float_text(row: int, x: float, text: String, color: String, sfx: String) -> void:
	var l := UiStyle.label(text, 26, Color.html(color), 8)
	l.size = l.get_minimum_size()
	# 체력 막대(머리 위) 보다 위에서 시작(2026-11-26 화면 확인: "깜짝!"이 막대에 반쯤 가렸음), 조금 더 오래
	var fx: Dictionary = lay.L["yard3_fx"]
	l.position = Vector2(lay.x_to_px(x) - l.size.x * 0.5, lay.row_feet_y(row) - lay.cell * float(fx["float_text_rise_cells"]))
	_fx.add_child(l)
	var t := create_tween().set_parallel()
	t.tween_property(l, "position:y", l.position.y - 30.0, float(fx["float_text_sec"])).set_ease(Tween.EASE_OUT)
	t.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(float(fx["float_text_sec"]) - 0.4)
	t.chain().tween_callback(l.queue_free)
	if sfx != "":
		Audio.play_sfx(sfx)


func _on_spirit_revealed(sp: BattleSim.Spirit) -> void:
	var v: Node2D = _views.get(sp.uid)
	if v:
		create_tween().tween_property(v, "modulate:a", 1.0, 0.25)
		_impact(v.position - Vector2(0, lay.cell * 0.4), Color.html(lay.L["yard3_fx"]["reveal_color"]))
	_float_text(sp.row, sp.x, lay.L["yard3_fx"]["reveal_text"], lay.L["yard3_fx"]["reveal_color"], "")


var _breath_last := {}   # 잡귀 uid → 마지막 불 연출 시각(실제 초)


## 화마 불: 잡귀 입에서 수호물로 푸른 불덩이 몇 개(틱마다 오는 신호를 간격을 두고 그림).
func _on_fire_breathed(sp: BattleSim.Spirit, g: BattleSim.Guardian) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	var fx: Dictionary = lay.L["yard3_fx"]
	if now - float(_breath_last.get(sp.uid, -99.0)) < float(fx["breath_every_sec"]):
		return
	_breath_last[sp.uid] = now
	var from := Vector2(lay.x_to_px(sp.x) - lay.cell * 0.3, lay.row_center_y(sp.row) - lay.cell * 0.1)
	var to := Vector2(lay.x_to_px(g.center_x()) + lay.cell * 0.2, lay.row_center_y(g.row) - lay.cell * 0.1)
	var c := Color.html(fx["breath_color"])
	for i in 3:
		var ball := Sprite2D.new()
		ball.texture = AmbientView.soft_dot()
		ball.modulate = c
		ball.scale = Vector2.ONE * (0.7 - i * 0.15)
		ball.position = from
		_fx.add_child(ball)
		var t := ball.create_tween().set_parallel()
		t.tween_property(ball, "position", to + Vector2(0, (i - 1) * 8.0), 0.28 + i * 0.05).set_delay(i * 0.04)
		t.tween_property(ball, "modulate:a", 0.0, 0.18).set_delay(0.22 + i * 0.05)
		t.chain().tween_callback(ball.queue_free)


func _on_guardian_sick(g: BattleSim.Guardian, sick: bool) -> void:
	var v = _views.get(g.uid)
	if v and v.has_method("set_tint"):
		v.set_tint(Color.html(lay.L["yard3_fx"]["sick_tint"]) if sick else Color.WHITE)


func _on_heads_shed(sp: BattleSim.Spirit, heads_left: int) -> void:
	var fx: Dictionary = lay.L["yard3_fx"]
	_float_text(sp.row, sp.x, fx["heads_text"] % heads_left, fx["heads_color"], "split")
	_shake(float(fx["heads_shake_px"]), 0.3)
	Haptics.buzz("split", lay.L)


## 이무기: 옆 줄로 휙 — 앞 줄에 먼지, 작은 포물선으로 옮겨 감.
func _on_spirit_hopped(sp: BattleSim.Spirit, from_row: int) -> void:
	_row_hops[sp.uid] = [lay.row_feet_y(from_row), Time.get_ticks_msec() / 1000.0]
	var dust := Color.html(lay.L["yard2_fx"]["dust_color"])
	_impact(Vector2(lay.x_to_px(sp.x), lay.row_feet_y(from_row) - 10.0), dust)
	_impact(Vector2(lay.x_to_px(sp.x), lay.row_feet_y(sp.row) - 10.0), dust)
	Audio.play_sfx("split")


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
