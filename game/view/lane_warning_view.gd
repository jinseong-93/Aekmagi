class_name LaneWarningView
extends Node2D
## 줄 위험 경고: 아무것도 막지 않는 잡귀가 담장 가까이 오면 그 줄의 담장 쪽 바닥이 붉게 맥박친다.
## 담장에 닿으면 바로 지므로(액막이 말고는 되돌릴 길 없음), "어느 줄이 곧 뚫리는지"를 미리 보여 준다.
## 가까울수록 진하고 빨리 뛴다. 막혀서 무는 잡귀는 넣지 않는다(장승 앞에 늘 쌓여 있어 경고가 끊이지 않게 됨).
## 판정은 안 함 — sim 값을 읽기만 한다. 수치는 layout.json lane_warning.

var sim: BattleSim
var lay: BattleLayout
var danger: Array[float] = []
var _time := 0.0
var _was_on := false


func setup(battle: BattleSim, layout: BattleLayout) -> void:
	sim = battle
	lay = layout
	danger.resize(sim.rows)


## 줄마다 위험도 0~1: 막히지 않은 잡귀가 start_cells 안으로 들어오면 0에서 시작해 담장(x=0)에서 1.
static func lane_danger(battle: BattleSim, start_cells: float) -> Array[float]:
	var out: Array[float] = []
	out.resize(battle.rows)
	out.fill(0.0)
	if battle.result != BattleSim.Result.PLAYING:
		return out
	for s in battle.spirits:
		if not s.alive or s.attacking or s.x >= start_cells:
			continue
		out[s.row] = maxf(out[s.row], clampf(1.0 - s.x / start_cells, 0.0, 1.0))
	return out


func max_danger() -> float:
	var m := 0.0
	for d in danger:
		m = maxf(m, d)
	return m


func _process(delta: float) -> void:
	_time += delta
	danger = lane_danger(sim, float(lay.L["lane_warning"]["start_cells"]))
	var on := max_danger() > 0.0
	if on or _was_on:
		queue_redraw()
	_was_on = on


## 맥박: 위험할수록 빨리. 0.35~1 사이로 출렁임(완전히 꺼지지 않게).
static func pulse(t: float, d: float, cfg: Dictionary) -> float:
	var hz := lerpf(float(cfg["pulse_hz_min"]), float(cfg["pulse_hz_max"]), d)
	return 0.35 + 0.65 * (0.5 + 0.5 * sin(t * TAU * hz))


func _draw() -> void:
	var cfg: Dictionary = lay.L["lane_warning"]
	var red := UiStyle.DANGER
	var wall := lay.wall_rect()
	var length := float(cfg["length_cells"]) * lay.cell
	for row in danger.size():
		var d: float = danger[row]
		if d <= 0.0:
			continue
		var a := float(cfg["max_alpha"]) * (0.4 + 0.6 * d) * pulse(_time, d, cfg)
		var top := lay.grid_top() + row * lay.cell
		var x0 := wall.position.x
		var x1 := lay.grid_left() + length
		# 담장 쪽이 진하고 마당 쪽으로 옅어지는 띠
		draw_polygon(PackedVector2Array([Vector2(x0, top), Vector2(x1, top), Vector2(x1, top + lay.cell), Vector2(x0, top + lay.cell)]),
			PackedColorArray([Color(red, a), Color(red, 0.0), Color(red, 0.0), Color(red, a)]))
		# 담장 칸 테두리(어느 줄의 담장인지)
		draw_rect(Rect2(x0, top, wall.size.x, lay.cell).grow(-4.0), Color(red, minf(1.0, a * 2.0)), false, 5.0)
