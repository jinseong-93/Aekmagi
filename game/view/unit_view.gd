class_name UnitView
extends Node2D
## 수호물·잡귀 한 명의 그림. 원점 = 발끝 가운데.
## res://assets/chars/<id>.png가 있으면 그 그림을, 없으면 같은 크기의 색 네모 + 이름을 그린다.
## 판정 로직 없음: 시그널로 받은 일을 보여 주기만 한다. 수치는 layout.json "anim".
##
## 노드 층(애니메이션끼리 서로 덮어쓰지 않게 나눔):
##   UnitView(위치) ─ _anim(숨쉬기·둥실거림·잡귀 반투명) ─ _body(배치 툭·공격 기울기·피격 번쩍/밀림·소멸) ─ 그림
##                 └ 체력 막대(숨쉬지 않음)

const CHAR_DIR := "res://assets/chars"
const HIT_FLASH := Color(1.9, 1.9, 1.9)
const DISSOLVE_SHADER: Shader = preload("res://view/shaders/dissolve.gdshader")

var box_px: float
var is_spirit: bool
var _anim_cfg: Dictionary
var _anim: Node2D
var _body: Node2D
var _hp_back: ColorRect
var _hp_fill: ColorRect
var _hp_trail: ColorRect   # 깎인 만큼 잠깐 남았다 줄어드는 잔상
var _trail_tween: Tween
var _flash_tween: Tween
var _motion_tween: Tween   # 공격·피격·물기 몸짓(새 몸짓이 오면 앞의 것을 끊고 새로)
var _last_bite := -100.0
var _tint := Color.WHITE   # 평소 색(감속되면 푸르게). 번쩍인 뒤 이 색으로 돌아온다.
var _t := 0.0
var _breath_period := 1.0
var _bob_period := 1.0
var _phase := 0.0
var _dying := false
var _last_chomp := -100.0
var _glow: Sprite2D
var unit_id := ""   # 어느 수호물·잡귀인지(첫 화면 등에서 확인용)
var _shadow: Sprite2D   # 발밑 그림자(숨쉬지 않음 — 바닥에 붙어 있음). 2026-11-09 화면 생기
var _glow_base_alpha := 0.0


func setup(id: String, display_name: String, color: Color, size_px: float, spirit: bool, anim: Dictionary) -> void:
	unit_id = id
	box_px = size_px
	is_spirit = spirit
	_anim_cfg = anim
	# 발밑 그림자: 바닥에 딛고 선 느낌(없으면 스티커처럼 떠 보임). 잡귀는 떠 있으니 더 옅게
	_shadow = Sprite2D.new()
	_shadow.texture = shadow_texture()
	_shadow.modulate = Color(0, 0, 0, float(anim["spirit_shadow_alpha"] if spirit else anim["shadow_alpha"]))
	_shadow.scale = Vector2(size_px * float(anim["shadow_w"]), size_px * float(anim["shadow_h"])) / 32.0
	_shadow.position = Vector2(0, -2)
	add_child(_shadow)
	_anim = Node2D.new()
	add_child(_anim)
	_body = Node2D.new()
	_anim.add_child(_body)
	var tex_path := CHAR_DIR.path_join(id + ".png")
	if ResourceLoader.exists(tex_path):
		var spr := Sprite2D.new()
		spr.texture = load(tex_path)
		spr.centered = false
		var s := box_px / float(spr.texture.get_height())
		spr.scale = Vector2(s, s)
		spr.position = Vector2(-spr.texture.get_width() * s * 0.5, -box_px)
		spr.use_parent_material = true
		_body.add_child(spr)
	else:
		_body.add_child(_make_placeholder(display_name, color))
	_make_hp_bar()

	# 캐릭터마다 박자가 다르게: 주기를 ±jitter 흔들고 시작 위상을 무작위로(화면 전용, 게임 결과와 무관)
	var j: float = anim["period_jitter"]
	_breath_period = float(anim["breath_period_sec"]) * randf_range(1.0 - j, 1.0 + j)
	_bob_period = float(anim["spirit_bob_period_sec"]) * randf_range(1.0 - j, 1.0 + j)
	_phase = randf() * TAU
	if is_spirit:
		_anim.modulate.a = anim["spirit_alpha"]


static var _shadow_tex: ImageTexture


## 그림자 그림: 가운데는 진하고 가장자리만 부드럽게(먼지용 점보다 속이 꽉 참 — 2026-11-09 너무 옅어 안 보였음).
static func shadow_texture() -> ImageTexture:
	if _shadow_tex == null:
		var n := 32
		var img := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x + 0.5 - n * 0.5, y + 0.5 - n * 0.5).length() / (n * 0.5)
				img.set_pixel(x, y, Color(1, 1, 1, clampf((1.0 - d) * 2.2, 0.0, 1.0)))
		_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex


func _process(delta: float) -> void:
	if _dying:
		return
	_t += delta
	# 숨쉬기: 발끝(원점) 기준으로 세로로 늘었다 줄었다, 가로는 반대로 조금(부피감 유지)
	var b := sin(TAU * _t / _breath_period + _phase) * float(_anim_cfg["breath_amp"])
	_anim.scale = Vector2(1.0 - b * 0.5, 1.0 + b)
	if _glow:
		_glow.modulate.a = _glow_base_alpha * (0.75 + 0.25 * sin(TAU * _t / _breath_period * 1.6 + _phase))
	if is_spirit:
		# 귀신은 떠 있으므로 위아래로 둥실
		var k := 0.5 + 0.5 * sin(TAU * _t / _bob_period + _phase)
		_anim.position.y = -float(_anim_cfg["spirit_bob_px"]) * k
		_shadow.scale.x = box_px * float(_anim_cfg["shadow_w"]) / 32.0 * (1.0 - 0.12 * k)   # 떠오르면 그림자가 작아짐


func _make_placeholder(display_name: String, color: Color) -> Control:
	var panel := Panel.new()
	panel.size = Vector2(box_px, box_px)
	panel.position = Vector2(-box_px * 0.5, -box_px)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.use_parent_material = true
	var sb := StyleBoxFlat.new()
	sb.bg_color = color if not is_spirit else Color(color, 0.82)
	sb.border_color = color.darkened(0.55)
	sb.set_border_width_all(5)
	sb.set_corner_radius_all(18 if not is_spirit else 48)
	panel.add_theme_stylebox_override("panel", sb)
	var label := Label.new()
	label.text = display_name
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size = panel.size
	label.add_theme_font_override("font", UiStyle.FONT)
	label.add_theme_font_size_override("font_size", 28)
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_color_override("font_outline_color", color.darkened(0.7))
	label.add_theme_constant_override("outline_size", 6)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.use_parent_material = true
	panel.add_child(label)
	return panel


func _make_hp_bar() -> void:
	var w := box_px * 0.7
	_hp_back = ColorRect.new()
	_hp_back.color = Color(0, 0, 0, 0.55)
	_hp_back.size = Vector2(w, 10)
	_hp_back.position = Vector2(-w * 0.5, -box_px - 18)
	_hp_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill = ColorRect.new()
	_hp_fill.color = Color("#7fd26b") if not is_spirit else Color("#e05a5a")
	_hp_fill.size = Vector2(w - 4, 6)
	_hp_fill.position = Vector2(2, 2)
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_trail = ColorRect.new()
	_hp_trail.color = Color(1, 0.95, 0.8, 0.85)
	_hp_trail.size = _hp_fill.size
	_hp_trail.position = _hp_fill.position
	_hp_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_back.add_child(_hp_trail)
	_hp_back.add_child(_hp_fill)
	_hp_back.visible = false
	add_child(_hp_back)


func show_hp(ratio: float) -> void:
	_hp_back.visible = ratio < 1.0
	var w := (_hp_back.size.x - 4) * clampf(ratio, 0.0, 1.0)
	_hp_fill.size.x = w
	if _hp_trail.size.x < w:  # 체력이 늘면(그슨대 커짐) 잔상도 바로
		_hp_trail.size.x = w
	elif not (_trail_tween and _trail_tween.is_running()):
		_trail_tween = create_tween()
		_trail_tween.tween_interval(_anim_cfg["hp_trail_delay_sec"])
		_trail_tween.tween_property(_hp_trail, "size:x", w, _anim_cfg["hp_trail_sec"]).set_ease(Tween.EASE_OUT)
		_trail_tween.tween_callback(func(): _hp_trail.size.x = _hp_fill.size.x)


## 일반 사건: 피격 번쩍 한 번(짧게).
func flash() -> void:
	if _flash_tween and _flash_tween.is_running():
		return
	_body.modulate = HIT_FLASH
	_flash_tween = create_tween()
	_flash_tween.tween_property(_body, "modulate", _tint, 0.1)


## 피격: 번쩍 + 맞은 반대쪽으로 확 밀리며 납작해지고 뒤로 젖혀졌다가, 그 자세로 아주 잠깐 멈춤(히트스톱) → 통 튀듯 제자리로.
## strength: 피해 크기에 따른 세기(작은 가시 0.6 ~ 도깨비·소금 2.2) — 큰 한 방일수록 크게 밀리고 오래 멈춤(2026-11-09 손맛).
## 일반 사건이라 화면 흔들림은 없음. 연달아 맞으면 매번 새로 밀림(앞 몸짓을 끊음).
func hit(strength: float = 1.0) -> void:
	flash()
	if _dying:
		return
	var back := 1.0 if is_spirit else -1.0   # 앞이 잡귀는 왼쪽, 수호물은 오른쪽 → 뒤는 그 반대
	var k := float(_anim_cfg["hit_squash"]) * minf(strength, 1.6)
	_snap_to(Vector2(back * float(_anim_cfg["hit_push_px"]) * strength, 0.0), Vector2(1.0 - k, 1.0 + k * 0.6), back * float(_anim_cfg["hit_tilt"]) * minf(strength, 1.6))
	_motion_tween = create_tween()
	_motion_tween.tween_interval(float(_anim_cfg["hit_hold_sec"]) * strength)
	_settle_chain(float(_anim_cfg["hit_push_sec"]))


## 공격(쏘기): 쏘는 순간 앞으로 확 내밀며 납작(움츠렸다 뱉는 느낌) → 살짝 지나쳤다가 제자리(follow-through).
## 투사체가 나오는 바로 그 순간에 맞춰야 해서 준비 동작은 넣지 않는다(sim이 이미 쐈음).
func attack() -> void:
	if _dying:
		return
	var fwd := -1.0 if is_spirit else 1.0
	var k := float(_anim_cfg["attack_squash"])
	_tween_to(Vector2(fwd * float(_anim_cfg["attack_lunge_px"]), 0.0), Vector2(1.0 + k, 1.0 - k), fwd * float(_anim_cfg["attack_tilt"]), float(_anim_cfg["attack_in_sec"]))
	_motion_tween.chain()
	_settle_chain(float(_anim_cfg["attack_out_sec"]))


## 잡귀가 수호물을 무는 중: bite_interval_sec마다 앞으로 덥석(매 프레임 불려도 됨).
## rate: 무는 빠르기(감속된 잡귀는 slow_factor만큼 느리게 물어서 피해도 그만큼 적다 — 눈으로도 보이게).
func bite(rate: float = 1.0) -> void:
	if _dying or _t - _last_bite < float(_anim_cfg["bite_interval_sec"]) / maxf(rate, 0.05):
		return
	_last_bite = _t
	var fwd := -1.0 if is_spirit else 1.0
	var k := float(_anim_cfg["bite_squash"])
	_tween_to(Vector2(fwd * float(_anim_cfg["bite_lunge_px"]), 0.0), Vector2(1.0 + k, 1.0 - k), fwd * 0.05, 0.07)
	_motion_tween.chain()
	_settle_chain(0.18)


func _kill_motion() -> void:
	if _motion_tween and _motion_tween.is_valid():
		_motion_tween.kill()


## 몸을 즉시 그 자세로(맞는 순간처럼 갑자기).
func _snap_to(offset: Vector2, sc: Vector2, rot: float) -> void:
	_kill_motion()
	_body.position = offset
	_body.scale = sc
	_body.rotation = rot


## 그 자세로 sec 동안 빠르게 이동.
func _tween_to(offset: Vector2, sc: Vector2, rot: float, sec: float) -> void:
	_kill_motion()
	_motion_tween = create_tween().set_parallel()
	_motion_tween.tween_property(_body, "position", offset, sec).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(_body, "scale", sc, sec).set_ease(Tween.EASE_OUT)
	_motion_tween.tween_property(_body, "rotation", rot, sec).set_ease(Tween.EASE_OUT)


## 제자리로: 살짝 지나쳤다 돌아오는 BACK 곡선(통 튀는 느낌).
func _settle(sec: float) -> void:
	_motion_tween = create_tween().set_parallel()
	_settle_chain(sec)


func _settle_chain(sec: float) -> void:
	_motion_tween.tween_property(_body, "position", Vector2.ZERO, sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_motion_tween.parallel().tween_property(_body, "scale", Vector2.ONE, sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_motion_tween.parallel().tween_property(_body, "rotation", 0.0, sec).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## 먹히는 중(수호물): 번쩍 없이 잠깐 움찔(납작). 매 틱 불려도 chomp_interval_sec마다 한 번만.
func chomp() -> void:
	if _dying or _t - _last_chomp < float(_anim_cfg["chomp_interval_sec"]):
		return
	_last_chomp = _t
	var k := float(_anim_cfg["chomp_squash"])
	var t := create_tween()
	t.tween_property(_body, "scale", Vector2(1.0 + k, 1.0 - k), 0.06)
	t.tween_property(_body, "scale", Vector2.ONE, 0.12).set_ease(Tween.EASE_OUT)


## 그림에서 뺀 빛을 코드로: 몸 뒤에 부드러운 동그라미를 더하기 혼합으로, 숨쉬듯 밝아졌다 어두워짐.
## cfg: layout.json "glow"[id] = {color, y(키 대비 높이), size(키 대비 크기), alpha}
func add_glow(cfg: Dictionary) -> void:
	_glow = Sprite2D.new()
	_glow.texture = _soft_dot()
	var px := box_px * float(cfg["size"])
	_glow.scale = Vector2.ONE * px / 32.0
	_glow.position = Vector2(0, -box_px * float(cfg["y"]))
	_glow.modulate = Color(Color.html(cfg["color"]), cfg["alpha"])
	_glow_base_alpha = cfg["alpha"]
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = mat
	_glow.show_behind_parent = true
	_anim.add_child(_glow)
	_anim.move_child(_glow, 0)


## 상태 색(감속 등). 같은 색이면 아무것도 안 함.
func set_tint(c: Color) -> void:
	if c == _tint:
		return
	_tint = c
	if not (_flash_tween and _flash_tween.is_running()):
		_body.modulate = _tint


## 도깨비 준비: 방망이를 치켜들듯 뒤로 크게 젖히며 살짝 커짐(windup_sec 동안), 그다음 강타에 맞춰 내려침.
func windup(sec: float) -> void:
	var t := create_tween().set_parallel()
	t.tween_property(_body, "rotation", -0.22, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.tween_property(_body, "scale", Vector2(1.08, 1.12), sec)
	t.chain().tween_property(_body, "rotation", 0.3, 0.06)


## 배치: 위에서 툭 떨어지며 찌그러졌다 복원.
func pop_in() -> void:
	_body.scale = Vector2(1.15, 0.8)
	_body.position.y = -24
	var t := create_tween().set_parallel()
	t.tween_property(_body, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_body, "position:y", 0.0, 0.14).set_ease(Tween.EASE_IN)


## 수호물 파괴(중요 사건): 조각이 튀어 떨어지며 퇴장. 거두기는 가벼운 먼지만(dust=true).
func shatter(dust: bool = false) -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = int(_anim_cfg["debris_count"]) if not dust else 8
	p.lifetime = 0.6
	p.position = Vector2(0, -box_px * (0.45 if not dust else 0.15))
	p.direction = Vector2(0, -1)
	p.spread = 70.0 if not dust else 90.0
	p.gravity = Vector2(0, 900) if not dust else Vector2(0, -30)
	p.initial_velocity_min = 150.0 if not dust else 20.0
	p.initial_velocity_max = 320.0 if not dust else 60.0
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 4.0 if not dust else 0.8
	p.scale_amount_max = 9.0 if not dust else 1.4
	if dust:
		p.texture = _soft_dot()
		var ramp := Gradient.new()
		var c := Color.html(_anim_cfg["dust_color"])
		ramp.set_color(0, Color(c, 0.7))
		ramp.set_color(1, Color(c, 0.0))
		p.color_ramp = ramp
	else:
		p.color = Color.html(_anim_cfg["debris_color"])   # 사각 조각(텍스처 없음 = 작은 네모)
	add_child(p)
	p.emitting = true
	vanish()


## 수호물 퇴장(파괴·거두기): 줄어들며 흐려진 뒤 스스로 지운다.
func vanish() -> void:
	_dying = true
	_kill_motion()   # 공격·피격 몸짓이 퇴장 연출과 다투지 않게
	_hp_back.visible = false
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 0.0, 0.25)
	t.tween_property(_body, "scale", Vector2(0.6, 1.25) if is_spirit else Vector2(1.2, 0.5), 0.25)
	t.chain().tween_interval(0.5 if _has_particles() else 0.0)   # 파편·먼지가 다 떨어질 때까지
	t.tween_callback(queue_free)


func _has_particles() -> bool:
	for c in get_children():
		if c is CPUParticles2D:
			return true
	return false


## 잡귀 소멸(중요 사건): 셰이더로 조각조각 흩어지고 연기가 피어오른다.
func dissolve() -> void:
	_dying = true
	_kill_motion()   # 공격·피격 몸짓이 퇴장 연출과 다투지 않게
	_hp_back.visible = false
	create_tween().tween_property(_shadow, "modulate:a", 0.0, float(_anim_cfg["dissolve_sec"]))
	# 마지막 한 방: 하얗게 번쩍하며 살짝 커진 채 아주 잠깐 멈췄다가(kill_hold_sec) 사라지기 시작(2026-11-09 손맛)
	_body.modulate = HIT_FLASH
	_body.scale = Vector2.ONE * float(_anim_cfg["kill_pop_scale"])
	var pop := create_tween()
	pop.tween_interval(float(_anim_cfg["kill_hold_sec"]))
	pop.tween_property(_body, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pop.parallel().tween_property(_body, "modulate", _tint, 0.12)
	var mat := ShaderMaterial.new()
	mat.shader = DISSOLVE_SHADER
	mat.set_shader_parameter("edge_color", Color.html(_anim_cfg["dissolve_edge_color"]))
	_body.material = mat
	var sec: float = _anim_cfg["dissolve_sec"]
	var smoke := _make_smoke()
	add_child(smoke)
	smoke.emitting = true
	var t := create_tween()
	t.tween_method(func(v: float): mat.set_shader_parameter("progress", v), 0.0, 1.0, sec)
	t.parallel().tween_property(_anim, "position:y", _anim.position.y - 14.0, sec)
	t.tween_interval(maxf(smoke.lifetime - sec, 0.0))
	t.tween_callback(queue_free)


func _make_smoke() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = false
	p.amount = int(_anim_cfg["smoke_count"])
	p.lifetime = 0.8
	p.explosiveness = 0.85
	p.position = Vector2(0, -box_px * 0.5)
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(box_px * 0.3, box_px * 0.3)
	p.direction = Vector2(0, -1)
	p.spread = 50.0
	p.gravity = Vector2(0, -40)
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 70.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.0
	p.texture = _soft_dot()
	var ramp := Gradient.new()
	var c := Color.html(_anim_cfg["smoke_color"])
	ramp.set_color(0, Color(c, 0.75))
	ramp.set_color(1, Color(c, 0.0))
	p.color_ramp = ramp
	return p


## 부드러운 동그라미(연기 한 알). 외부 그림 없이 그라디언트로 만든다.
static var _dot_cache: Texture2D

static func _soft_dot() -> Texture2D:
	if _dot_cache == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 32
		tex.height = 32
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(0.5, 0.0)
		_dot_cache = tex
	return _dot_cache
