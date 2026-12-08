extends Node2D
## 전투 씬: BattleSim을 고정 틱으로 돌리고, 입력을 sim 조작(place / collect_drop)으로 바꾼다.
## 그리기는 view/(BattleView, Hud)가 한다.

const DEFAULT_STAGE := "stage_01"
const MAX_TICKS_PER_FRAME := 8   # 프레임이 크게 늦어져도 한 번에 따라잡는 최대 틱 수

var sim: BattleSim
var lay: BattleLayout
var view: BattleView
var hud: Hud
var tutorial: TutorialView   # 첫 스테이지 안내(없으면 null)
var selected_card := ""
var stage_id := ""
var _acc := 0.0


## 화면 가장자리를 살짝 어둡게(시선이 마당 가운데로). 값은 layout.json vignette.
func _make_vignette(vp: Vector2) -> ColorRect:
	var cfg: Dictionary = DataDB.layout["vignette"]
	var r := ColorRect.new()
	r.name = "Vignette"
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = vp
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://view/shaders/vignette.gdshader")
	mat.set_shader_parameter("tint", Color.html(cfg["color"]))
	mat.set_shader_parameter("inner", float(cfg["inner"]))
	mat.set_shader_parameter("outer", float(cfg["outer"]))
	mat.set_shader_parameter("strength", float(cfg["strength"]))
	mat.set_shader_parameter("aspect", Vector2(vp.x / vp.y, 1.0))
	r.material = mat
	return r


## 이 판에 쓸 스테이지: 카드는 출진 준비에서 고른 것(이 스테이지 것일 때), 없으면 추천 카드(카드가 적은 판은 전부).
static func battle_stage(id: String) -> Dictionary:
	var st: Dictionary = DataDB.get_stage(id).duplicate()
	var chosen: Array = []
	if GameState.current_stage_id == id:
		for c in GameState.selected_cards:
			if st["cards"].has(c):
				chosen.append(c)
	if chosen.is_empty():
		chosen = DataLoader.recommend_loadout(st, DataDB.guardians, DataDB.spirits, int(DataDB.balance["loadout_max"]))
	st["cards"] = chosen
	return st


func _ready() -> void:
	stage_id = GameState.current_stage_id if GameState.current_stage_id != "" else DEFAULT_STAGE
	sim = BattleSim.new(DataDB.all, battle_stage(stage_id))
	var vp := get_viewport().get_visible_rect().size
	lay = BattleLayout.new(DataDB.layout, sim.rows, sim.cols, vp, _safe_left_px(vp))

	view = BattleView.new()
	add_child(view)
	# 카메라: 평소엔 화면 가운데(카메라 없는 것과 똑같이 보임). 보스 등장 때만 살짝 당김. HUD는 CanvasLayer라 안 움직임.
	var cam := Camera2D.new()
	cam.position = vp * 0.5
	add_child(cam)
	cam.make_current()
	view.camera = cam
	view.setup(sim, lay)

	var ui := CanvasLayer.new()
	add_child(ui)
	ui.add_child(_make_vignette(vp))   # HUD보다 먼저 붙여 HUD 아래·전장 위
	hud = Hud.new()
	ui.add_child(hud)
	hud.setup(sim, lay)
	hud.gate_fog = view.gate_surge == null   # 조각 배경 마당은 대문 안개를 BattleView가 그림
	view.collect_target = hud.talisman_target()
	hud.card_pressed.connect(_on_card_pressed)
	hud.retry_pressed.connect(func():
		_log_result("retry")   # 판 도중 다시 하기(끝난 판은 이미 기록됨)
		SceneFader.reload())
	hud.next_pressed.connect(_go_next)
	hud.unlock_pressed.connect(func():
		var p := PurchasePanel.new()
		ui.add_child(p)
		p.purchased.connect(_go_next))   # 사면 바로 다음 마당으로
	hud.skip_requested.connect(_end_slowmo)
	hud.select_pressed.connect(func(): _leave_to("res://scenes/stage_select.tscn"))
	hud.ending_pressed.connect(func():
		GameState.ending_credits_only = false
		_leave_to("res://scenes/ending.tscn"))
	hud.main_pressed.connect(func(): _leave_to("res://scenes/main_menu.tscn"))
	hud.menu_pressed.connect(open_menu)
	hud.fast_pressed.connect(func():
		GameState.fast_forward = not GameState.fast_forward
		hud.set_fast(GameState.fast_forward))
	hud.set_fast(GameState.fast_forward)
	hud.resume_pressed.connect(close_menu)
	hud.settings_pressed.connect(func(): hud.show_settings())
	hud.help_pressed.connect(func(): hud.show_help())
	# Esc(PC)로 메뉴 열고 닫기 — 멈춘 동안에도 들어야 해서 따로 둔 노드가 받는다
	var esc := EscCatcher.new()
	esc.process_mode = Node.PROCESS_MODE_ALWAYS
	esc.pressed.connect(func(): close_menu() if get_tree().paused else open_menu())
	add_child(esc)
	sim.battle_ended.connect(_on_battle_ended)
	# 하던 판으로 적어 둠 — 끝나기 전에 앱이 꺼지면 다음에 켤 때 다시 할지 물음(_exit_tree에서 지우지 않는 게 핵심)
	_try = PlayLog.next_try(stage_id)
	SaveManager.set_in_progress(stage_id, Array(sim.stage["cards"]))
	SaveManager.data["in_progress"]["try"] = _try   # 꺼졌을 때 기록에 쓰임
	SaveManager.save()
	sim.amakki_used.connect(func(row: int): _rec_amakki.append([snappedf(sim.time_sec, 0.1), row]))
	sim.guardian_placed.connect(_on_placed_for_log)
	# 음악: 큰 웨이브 경고·우두머리 등장 → 긴장 곡으로 겹쳐 넘어감, 판이 끝나거나 화면을 떠나면 원래 곡
	# (2026-11-09 사용자: "1번 음악 진행해줘")
	sim.big_wave_warning.connect(_on_big_wave_music)
	sim.spirit_spawned.connect(_on_spawn_music)
	sim.spirit_spawned.connect(func(s): _met[s.def_id] = true)   # 도감: 만난 잡귀(끝날 때 저장)
	Audio.play_music_role("autoplay", _yard())   # 앞 판이 긴장 곡에서 끝났어도 새 판은 그 마당 곡으로
	if TutorialView.should_show(stage_id, DataDB.tutorial):
		tutorial = TutorialView.new()
		ui.add_child(tutorial)
		tutorial.setup(sim, lay, hud, DataDB.tutorial)
		# 안내 중엔 액막이를 연습용으로 더 줌 — 써 봐도 이 판의 한 번은 남고 "액막이 없이" 별도 그대로.
		# 안내가 끝나면(다 봤든 건너뛰었든) 안 쓴 연습용은 거둠.
		sim.amakki_left += int(DataDB.tutorial["bonus_amakki"])
		tutorial.finished.connect(func(_skipped): sim.amakki_left = mini(sim.amakki_left, int(sim.balance["amakki"]["charges"])))
	# 새 잡귀·새 수호물 소개: 닫을 때까지 판을 흘리지 않음(로드맵 2c)
	var intros := IntroCard.entries_for(stage_id, DataDB.get_stage(stage_id), DataDB.all, str(DataDB.tutorial.get("stage", "")))
	if not intros.is_empty():
		intro = IntroCard.new()
		ui.add_child(intro)
		intro.setup(intros, DataDB.all, vp, float(DataDB.balance["game_speed"]))
		intro.closed.connect(func():
			intro = null
			_start_lesson(ui))   # 짧은 안내는 소개를 닫은 뒤에(소개 창 뒤에 말풍선이 깔리지 않게)
	else:
		_start_lesson(ui)


## 짧은 안내(2판 장승 등): 이 판에 띄울 것이 있으면 튜토리얼과 같은 말풍선으로. tutorial 칸을 같이 씀.
func _start_lesson(ui: CanvasLayer) -> void:
	if tutorial != null:
		return
	var cfg := TutorialView.lesson_for(stage_id, DataDB.tutorial)
	if cfg.is_empty():
		return
	tutorial = TutorialView.new()
	ui.add_child(tutorial)
	tutorial.setup(sim, lay, hud, cfg)


var _met := {}   # 이 판에서 나온 잡귀 id
var intro: IntroCard   # 새 잡귀·수호물 소개(열려 있을 때만)
var sim_usec_last_frame := 0   # 성능 측정용: 이번 프레임에 시뮬레이션 계산에 쓴 시간(µs)


func _process(delta: float) -> void:
	if intro != null:
		return   # 소개를 읽는 동안 판은 멈춰 있음
	# 실제 1초에 게임 시간이 game_speed초 흐름(모든 것이 같이 빨라져 밸런스는 그대로).
	# 2026-11-08 사용자: "게임 진행이 너무 느린것같아" → 1.5배
	# 빨리 감기(2026-11-09 로드맵 2b): 틱을 더 자주 돌릴 뿐이라 판 결과는 같음(연출 Tween은 실제 시간 그대로)
	_rec_play_sec += delta
	if GameState.fast_forward:
		_rec_ff_sec += delta
	_acc += delta * float(DataDB.balance["game_speed"]) * (float(DataDB.balance["fast_forward_scale"]) if GameState.fast_forward else 1.0)
	var n := 0
	var t0 := Time.get_ticks_usec()
	while _acc >= sim.dt and n < MAX_TICKS_PER_FRAME:
		sim.tick()
		_acc -= sim.dt
		n += 1
	sim_usec_last_frame = Time.get_ticks_usec() - t0
	if n == MAX_TICKS_PER_FRAME:
		_acc = minf(_acc, sim.dt)
	view.alpha = clampf(_acc / sim.dt, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if sim.result != BattleSim.Result.PLAYING:
		return
	var pos: Vector2 = event.position
	var drop_uid := view.drop_at(pos)
	if drop_uid >= 0:
		sim.collect_drop(drop_uid)
		get_viewport().set_input_as_handled()
		return
	var cell := lay.px_to_cell(pos)
	if selected_card == UiStyle.AMAKKI_TOOL:
		# 줄만 맞으면 됨(담장 칸·오른쪽 안개 쪽을 눌러도 그 줄)
		var g := lay.grid_rect()
		if pos.y >= g.position.y and pos.y < g.end.y:
			sim.use_amakki(int((pos.y - g.position.y) / lay.cell))
		_select("")
		get_viewport().set_input_as_handled()
		return
	if selected_card == "":
		_show_info_at(pos, cell)   # 카드 없이 누르면: 잡귀·수호물 정보(빈 곳이면 닫기)
		return
	if cell.x < 0:
		_select("")
		return
	if selected_card == UiStyle.REMOVE_TOOL:
		if sim.remove_guardian(cell.x, cell.y):
			_select("")
		get_viewport().set_input_as_handled()
		return
	match sim.can_place(selected_card, cell.x, cell.y):
		BattleSim.PlaceError.OK:
			sim.place(selected_card, cell.x, cell.y)
			_select("")
		BattleSim.PlaceError.NOT_ENOUGH_TALISMAN:
			hud.shake_talisman()
			view.flash_cell(cell.x, cell.y, "")
		var err:
			# 차 있는 칸·잡귀가 있는 칸 등: 선택은 유지하고 이유만 보여 준다
			var key: String = BattleSim.PlaceError.keys()[err]
			view.flash_cell(cell.x, cell.y, DataDB.layout["place_reject_text"].get(key, ""))
	get_viewport().set_input_as_handled()


## 이 판의 마당(stage.yard) — 마당마다 곡이 다름.
func _yard() -> String:
	return str(sim.stage.get("yard", "folk"))


func _on_big_wave_music(_label: String) -> void:
	if Audio.music_name != Audio.music_for("boss", _yard()):   # 우두머리 곡이 흐르는 중이면 그대로
		Audio.play_music_role("tense", _yard())


func _on_spawn_music(s: BattleSim.Spirit) -> void:
	if sim.spirit_defs[s.def_id].get("boss", false):
		Audio.play_music_role("boss", _yard())


func _on_battle_ended(won: bool, _row: int) -> void:
	_log_result("win" if won else "lose")
	SaveManager.clear_in_progress()   # 끝난 판은 "하던 판"이 아님
	Audio.play_music_role("autoplay", _yard())
	SaveManager.mark_met(_met.keys())
	_select("")
	Haptics.buzz("win" if won else "lose", DataDB.layout)
	Audio.play_sfx("win" if won else "lose")
	if won:
		_victory_slowmo()
	var number := DataLoader.stage_number(stage_id)
	var unlocked: Array = []
	var stars: Array = []
	var challenge := DataLoader.is_challenge(stage_id)   # 도전 판: 새 수호물·별 없음(별은 마당 판으로만 모음)
	if won:
		SaveManager.mark_cleared(stage_id)
		if not challenge:
			unlocked = DataLoader.unlocks_after(number, DataDB.guardians)
			stars = Stars.evaluate(sim, won)
			SaveManager.record_stars(stage_id, stars)
	var hint: String = DefeatHint.pick(sim).get("text", "")   # 졌을 때만: 왜 졌는지 한 줄
	# 이 판이 그 마당의 마지막인지·게임의 마지막인지(결과 창 글이 달라짐)
	var next_id := DataDB.next_stage_id(stage_id)
	var yard_id := str(DataDB.get_stage(stage_id).get("yard", "folk"))
	var yard_done := not challenge and (next_id == "" or str(DataDB.get_stage(next_id).get("yard", "folk")) != yard_id)
	hud.show_result(won, {"has_next": next_id != "", "next_locked": next_id != "" and not Store.can_play(next_id), "unlocked_ids": unlocked, "stars": stars, "hint": hint, "challenge": challenge,
		"yard_name": DataDB.layout["yards"][yard_id]["name"], "yard_done": yard_done, "all_done": not challenge and next_id == "",
		"star_total": SaveManager.total_stars(), "star_max": DataDB.stage_order.size() * DataDB.balance["stars"].size()})


## 플레이 기록(2026-11-26): 판마다 한 줄. 판 결과와 무관(sim 값을 읽기만).
var _try := 0
var _logged := false
var _rec_play_sec := 0.0   # 실제로 판이 흐른 시간(소개·멈춤 제외)
var _rec_ff_sec := 0.0     # 그중 빨리 감기를 켠 시간
var _rec_amakki: Array = []   # [게임 초, 줄]
var _rec_first: Array = []    # 처음 몇 초 동안 놓은 수호물(차례대로)
var _rec_placed := {}         # 수호물별로 놓은 수


func _on_placed_for_log(g: BattleSim.Guardian) -> void:
	_rec_placed[g.def_id] = int(_rec_placed.get(g.def_id, 0)) + 1
	if sim.time_sec <= float(DataDB.balance["play_log"]["first_window_sec"]):
		_rec_first.append(g.def_id)


## result: win · lose · retry(판 도중 다시 하기) · quit(판 도중 메뉴로) — 한 판에 한 번만.
func _log_result(result: String) -> void:
	if _logged:
		return
	if result in ["retry", "quit"] and sim.result != BattleSim.Result.PLAYING:
		return
	_logged = true
	var won := result == "win"
	PlayLog.append({"stage": stage_id, "try": _try, "result": result,
		"play_sec": snappedf(_rec_play_sec, 0.1), "game_sec": snappedf(sim.time_sec, 0.1), "ff_sec": snappedf(_rec_ff_sec, 0.1),
		"defeated": sim.spirits_defeated, "breach_row": sim.breached_row, "breach_by": sim.breached_by,
		"amakki": _rec_amakki, "first_placed": _rec_first, "placed": _rec_placed,
		"stars": Stars.evaluate(sim, won) if won else [], "cards": Array(sim.stage["cards"])})


## 클라이맥스: 마지막 퇴치 순간 잠깐 느리게(히트스톱 느낌) → 원래 속도. 판은 이미 끝나 결과엔 영향 없음.
var _time_scale_before_slowmo := -1.0


func _victory_slowmo() -> void:
	var anim: Dictionary = DataDB.layout["anim"]
	var prev := Engine.time_scale
	_time_scale_before_slowmo = prev
	Engine.time_scale = prev * float(anim["victory_slowmo_scale"])
	await get_tree().create_timer(float(anim["victory_slowmo_sec"]), true, false, true).timeout
	if is_inside_tree() and _time_scale_before_slowmo >= 0.0:
		Engine.time_scale = prev
		_time_scale_before_slowmo = -1.0


## 결과 연출을 탭으로 넘기면 슬로모션도 바로 끝냄.
func _end_slowmo() -> void:
	if _time_scale_before_slowmo >= 0.0:
		Engine.time_scale = _time_scale_before_slowmo
		_time_scale_before_slowmo = -1.0


## 슬로모션 도중 화면을 떠나도 게임 속도가 느린 채로 남지 않게.
func _exit_tree() -> void:
	Audio.play_music_role("autoplay")
	SaveManager.mark_met(_met.keys())   # 판 도중에 나가도 만난 잡귀는 도감에
	if get_tree().paused:
		get_tree().paused = false   # 멈춘 채로 다른 화면에 가면 그 화면이 얼어 버림
	if _time_scale_before_slowmo >= 0.0:
		Engine.time_scale = _time_scale_before_slowmo


## 잠깐 멈춤: 판이 진행 중일 때만. 시뮬레이션·연출·안내가 모두 멈춘다(tree.paused).
func open_menu() -> void:
	if sim.result != BattleSim.Result.PLAYING or get_tree().paused:
		return
	_select("")
	get_tree().paused = true
	hud.show_pause_menu()


func close_menu() -> void:
	hud.hide_pause_menu()
	get_tree().paused = false
	_acc = 0.0   # 멈춘 동안 쌓인 시간 없음(혹시 모를 따라잡기 방지)


## 폰에서 앱이 뒤로 가면(전화·알림) 자동으로 멈춤.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile"):
		open_menu()


func _leave_to(scene_path: String) -> void:
	_log_result("quit")   # 판 도중 메뉴로 나감(끝난 판은 이미 기록됨)
	SaveManager.clear_in_progress()   # 메뉴로 스스로 나간 판도 "하던 판"이 아님(꺼지거나 튕긴 것만 남김)
	SceneFader.go_to(scene_path)   # 멈춤은 장면을 바꾸기 직전에 풀림


class EscCatcher extends Node:
	signal pressed

	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_cancel"):
			pressed.emit()
			get_viewport().set_input_as_handled()


func _go_next() -> void:
	if SceneFader.busy:
		return
	# 마당 고르기에서 들어갈 때와 같은 길로(새로 열린 카드를 들고, 카드가 많은 판은 출진 준비부터)
	SceneFader.go_to(GameState.begin_stage(DataDB.next_stage_id(stage_id)))


func _on_card_pressed(card_id: String) -> void:
	if sim.result != BattleSim.Result.PLAYING:
		return
	if card_id == UiStyle.AMAKKI_TOOL and sim.amakki_left <= 0 and selected_card != card_id:
		return   # 다 쓴 액막이는 골라지지 않음
	_select("" if selected_card == card_id else card_id)
	if selected_card != "" and not selected_card.begins_with("@") and sim.talisman < int(sim.guardian_defs[card_id]["cost"]):
		hud.shake_talisman()


func _select(card_id: String) -> void:
	selected_card = card_id
	hud.set_selected(card_id)
	view.set_selected_card(card_id)
	if card_id != "" and not card_id.begins_with("@"):   # 도구(거두기·액막이)는 정보 창 없음
		hud.show_card_info(card_id)   # 고르는 순간 그 수호물 정보
	else:
		hud.hide_info()


## 카드를 안 고른 채 누른 곳: 잡귀 > 놓인 수호물 순으로 정보. 아무것도 없으면 창 닫기.
func _show_info_at(pos: Vector2, cell: Vector2i) -> void:
	var s := view.spirit_at(pos)
	if s:
		hud.show_unit_info(s, true, view.unit_rect(s.uid))
		return
	if cell.x >= 0:
		var g := sim.guardian_at(cell.x, cell.y)
		if g:
			hud.show_unit_info(g, false, view.unit_rect(g.uid))
			return
	hud.hide_info()


## 왼쪽 노치(안전 영역 밖) 폭을 화면 좌표로. 모바일에서만. (메뉴 화면들도 같이 씀)
func _safe_left_px(vp: Vector2) -> float:
	return UiStyle.safe_left_px(vp)
