extends Node
## 성능 측정 판(guides/testing.md "성능 측정"): 진짜 전투 화면에 잡귀 60마리 + 투사체 200개를 계속 유지하고
## 평균 FPS·1% 저점·프레임당 CPU 시간·시뮬레이션 시간·그리기 호출 수를 잰다.
## 실행: 에디터에서 이 씬(tests/perf/perf_bench.tscn)을 열고 F6. 또는
##   GODOT --path game res://tests/perf/perf_bench.tscn            (창 — FPS는 이것으로)
##   GODOT --headless --path game res://tests/perf/perf_bench.tscn (화면 없이 — CPU 시간만 의미 있음)
## 결과는 화면 왼쪽 위와 출력 창에 나온다. tests/perf.md에 날짜·기기와 함께 옮겨 적는다.
## 게임 판정은 바꾸지 않는다: 측정용으로 수호물·잡귀 체력만 아주 크게 해서 판이 안 끝나게 한다.

@export var spirit_count := 60
@export var projectile_count := 200
@export var warmup_sec := 3.0
@export var measure_sec := 15.0
@export var quit_when_done := true
const STAGE := "stage_10"
const SEED := 20261108

var battle: Node2D
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _frame_sec: PackedFloat32Array = []
var _cpu_usec: PackedFloat32Array = []
var _sim_usec: PackedFloat32Array = []
var _draw_calls: PackedFloat32Array = []
var _nodes := 0
var _label: Label
var _done := false
var _shooters: Array = []


func _ready() -> void:
	# 명령줄로 조건 바꾸기: -- spirits=60 projectiles=0 measure=5
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		if kv.size() == 2:
			match kv[0]:
				"spirits": spirit_count = int(kv[1])
				"projectiles": projectile_count = int(kv[1])
				"measure": measure_sec = float(kv[1])
	_rng.seed = SEED
	GameState.current_stage_id = STAGE
	SaveManager.data["tutorial_done"] = true   # 안내 말풍선 없이(파일엔 안 씀)
	battle = load("res://scenes/battle.tscn").instantiate()
	add_child(battle)
	var sim: BattleSim = battle.sim
	sim.talisman = 1000000
	for r in sim.rows:
		for c in 4:
			sim.place("haetae", r, c)
			sim.card_cooldowns["haetae"] = 0.0
	for r in sim.rows:
		for c in 4:
			var g := sim.guardian_at(r, c)
			if g:
				g.max_hp = 1e12
				g.hp = 1e12
				_shooters.append(g)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(20, 200)
	_label.add_theme_font_size_override("font_size", 28)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 8)
	layer.add_child(_label)


func _process(delta: float) -> void:
	if _done:
		return
	var sim: BattleSim = battle.sim
	# 잡귀 유지: 모자라면 오른쪽에서 새로(체력 아주 크게 → 해태 앞에서 막혀 물고, 계속 맞음)
	while sim.spirits.size() < spirit_count:
		var s := sim._spawn_spirit("egg_ghost", _rng.randi_range(0, sim.rows - 1), _rng.randf_range(5.0, 9.4))
		s.max_hp = 1e12
		s.hp = 1e12
	# 투사체 유지: 모자라면 아무 해태에서 바로 쏨(피해 0 — 맞는 연출은 그대로)
	var guard := 0
	while sim.projectiles.size() < projectile_count and guard < projectile_count:
		sim.fire_projectile(_shooters[_rng.randi_range(0, _shooters.size() - 1)], 0.0, 6.0)
		guard += 1
	_t += delta
	if _t < warmup_sec:
		_label.text = "준비 중… %.0f" % (warmup_sec - _t)
		return
	_frame_sec.append(delta)
	_cpu_usec.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1e6)
	_sim_usec.append(battle.sim_usec_last_frame)
	_draw_calls.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	_nodes = int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	_label.text = "측정 중 %.0f초 · 잡귀 %d · 투사체 %d · FPS %d" % [measure_sec - (_t - warmup_sec), sim.spirits.size(), sim.projectiles.size(), Engine.get_frames_per_second()]
	if _t >= warmup_sec + measure_sec:
		_finish()


func _finish() -> void:
	_done = true
	var r := summarize(_frame_sec, _cpu_usec, _sim_usec, _draw_calls)
	var line := "잡귀 %d · 투사체 %d · %d프레임 | 평균 %.1f FPS · 1%% 저점 %.1f FPS | CPU(프레임 처리) 평균 %.2fms · 최대 %.2fms | 시뮬레이션 평균 %.2fms | 그리기 호출 평균 %.0f | 노드 %d" % [
		spirit_count, projectile_count, r["frames"], r["avg_fps"], r["low1_fps"], r["cpu_avg_ms"], r["cpu_max_ms"], r["sim_avg_ms"], r["draw_avg"], _nodes]
	print("PERF ", line)
	_label.text = "측정 끝\n" + line.replace(" | ", "\n")
	if quit_when_done:
		get_tree().quit()


## 평균 FPS = 프레임 수 / 걸린 시간. 1% 저점 = 가장 느린 1% 프레임들의 평균 FPS.
static func summarize(frame_sec: PackedFloat32Array, cpu_usec: PackedFloat32Array, sim_usec: PackedFloat32Array, draw_calls: PackedFloat32Array) -> Dictionary:
	var n := frame_sec.size()
	var total := 0.0
	for d in frame_sec:
		total += d
	var sorted := Array(frame_sec)
	sorted.sort()
	var k := maxi(1, int(ceil(n * 0.01)))
	var slow := 0.0
	for i in k:
		slow += sorted[n - 1 - i]
	return {
		"frames": n,
		"avg_fps": n / total if total > 0.0 else 0.0,
		"low1_fps": k / slow if slow > 0.0 else 0.0,
		"cpu_avg_ms": _avg(cpu_usec) / 1000.0,
		"cpu_max_ms": (Array(cpu_usec).max() if n > 0 else 0.0) / 1000.0,
		"sim_avg_ms": _avg(sim_usec) / 1000.0,
		"draw_avg": _avg(draw_calls),
	}


static func _avg(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var s := 0.0
	for v in a:
		s += v
	return s / a.size()
