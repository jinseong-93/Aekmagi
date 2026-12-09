extends SceneTree
## 앱스토어 스크린샷(2026-12-09 사용자: "4번 스토어 자료 진행해줘"). 게임 판정은 바꾸지 않는다.
## 판 장면은 봇(StageBot)이 실제로 두는 판을 정해진 시각까지 돌린 뒤 찍는다(같은 시드 → 같은 장면).
## 실행(저장소 루트, 기기 크기마다):
##   AEKMAGI_LANG=ko xvfb-run -a GODOT --path game --resolution 2868x1320 -s res://tests/screens/store_shots.gd -- <저장폴더>
## 진짜 저장은 건드리지 않는다(임시 저장 경로). AEKMAGI_LANG=en이면 영어.

const TEMP_SAVE := "user://store_shots_save.json"
const TICKS_PER_FRAME := 8

var _out := "user://store_shots"
var _frame := 0
var _steps: Array = []
var _wait := 0
var _scene: Node
var _bot: StageBot
var _until_sec := 0.0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_steps = [
		_setup,
		# 1. 마당 1 우두머리 판: 그슨대가 커지며 다가옴
		func(): _battle("stage_10", 214.0), _shot.bind("1_battle_dusk"),
		# 2. 마당 3 궁궐: 방상시·드므·처용탈과 구미호·화마
		func(): _battle("stage_25", 192.0), _shot.bind("2_battle_palace"),
		# 3. 마당 2 서낭당
		func(): _battle("stage_18", 150.0), _shot.bind("3_battle_shrine"),
		# 4. 마당 고르기(궁궐)
		func(): _open("res://scenes/stage_select.tscn"), func(): _scene.show_yard("palace"), _shot.bind("4_select"),
		# 5. 도감(구미호 옛이야기)
		func(): _open("res://scenes/codex.tscn"), func(): _scene.select("gumiho"), _shot.bind("5_codex"),
		# 6. 출진 준비
		func(): _stage("stage_25"); _open("res://scenes/loadout.tscn"), _touch_hint, _shot.bind("6_loadout"),
		# 심사용: 구매 창(체험판)
		func(): _root("Store").force_trial = true; _root("SaveManager").data["full_unlocked"] = false; _open("res://scenes/stage_select.tscn"), func(): _scene.open_purchase(), _shot.bind("review_purchase"),
		_finish,
	]


func _root(n: String) -> Node:
	return root.get_node(n)


func _setup() -> void:
	var sm := _root("SaveManager")
	sm.save_path = TEMP_SAVE
	sm.data = sm.default_data()
	sm.data["tutorial_done"] = true
	sm.data["full_unlocked"] = true
	sm.data["lessons_done"] = ["jangseung"]
	var db := _root("DataDB")
	var stars := [[true, true, true], [true, true, false], [true, false, true]]
	var i := 0
	for id in db.stage_order:
		sm.data["cleared_stages"].append(id)
		sm.data["stars"][id] = stars[i % 3]
		i += 1
	for id in db.spirits:
		sm.data["met_spirits"].append(id)
		sm.data["seen_intros"].append(id)
	for id in db.guardians:
		sm.data["seen_intros"].append(id)


func _stage(id: String) -> void:
	var gs := _root("GameState")
	gs.current_stage_id = id
	var db := _root("DataDB")
	var st: Dictionary = db.stages[id]
	gs.selected_cards = PackedStringArray(DataLoader.recommend_loadout(st, db.guardians, db.spirits, int(db.balance["loadout_max"])))


## 판을 열고 봇이 두며 game_sec까지 빠르게 돌린다(화면은 신호로 따라 그림).
func _battle(id: String, game_sec: float) -> void:
	_stage(id)
	_open("res://scenes/battle.tscn")
	_root("GameState").fast_forward = false
	_bot = StageBot.new(_scene.sim)
	_bot.strategy = "wall"   # 이 판들을 끝까지 버티는 쪽(bot_runner의 두 전략 중)
	_until_sec = game_sec


## 모바일 빌드에서 보이는 안내 글(PC에선 마우스 안내가 나옴) — 스크린샷은 아이폰 화면이므로.
func _touch_hint() -> void:
	_scene.hint_label.text = _root("DataDB").layout["loadout"]["hint_touch"]


func _open(path: String) -> void:
	if _scene != null and is_instance_valid(_scene):
		_scene.queue_free()
	_bot = null
	paused = false
	_scene = load(path).instantiate()
	root.add_child(_scene)
	_wait = 40


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


func _finish() -> void:
	_root("Store").force_trial = false
	var sm := _root("SaveManager")
	if FileAccess.file_exists(TEMP_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE))
	sm.save_path = sm.DEFAULT_PATH
	quit()


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 5:
		return false
	if _bot != null:
		var sim: BattleSim = _scene.sim
		if sim.result == BattleSim.Result.PLAYING and sim.time_sec < _until_sec:
			for k in TICKS_PER_FRAME:
				_bot.step()
				sim.tick()
			return false
		_bot = null
		_scene.set_process(false)   # 그 순간에 멈춰 찍음
		_wait = 20
		return false
	if _wait > 0:
		_wait -= 1
		return false
	if _steps.is_empty():
		return false
	var step: Callable = _steps.pop_front()
	step.call()
	if _wait == 0:
		_wait = 12
	return false

