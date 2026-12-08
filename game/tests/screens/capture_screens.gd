extends SceneTree
## 화면 확인용: 주요 화면을 차례로 띄워 스크린샷을 남긴다(영어 지원 확인 — 2026-12-08). 게임 판정은 바꾸지 않는다.
## 실행(저장소 루트): AEKMAGI_LANG=en xvfb-run -a GODOT --path game --resolution 1920x1080 -s res://tests/screens/capture_screens.gd -- <저장폴더>
## 진짜 저장은 건드리지 않는다(임시 저장 경로). AEKMAGI_LANG을 빼면 한국어로 찍는다.

const TEMP_SAVE := "user://capture_screens_save.json"

var _out := "user://shots"
var _frame := 0
var _steps: Array = []
var _wait := 0
var _scene: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	_steps = [
		_setup,
		func(): _open("res://scenes/main_menu.tscn"), _shot.bind("01_menu"),
		func(): _scene.settings_button.pressed.emit(), _shot.bind("02_settings"),
		func(): _open("res://scenes/main_menu.tscn"), func(): _scene.help_button.pressed.emit(), _shot.bind("03_help"),
		func(): _open("res://scenes/stage_select.tscn"), _shot.bind("04_select_folk"),
		func(): _scene.show_yard("palace"), _shot.bind("05_select_palace"),
		func(): _open("res://scenes/codex.tscn"), func(): _scene.select("gumiho"), _shot.bind("06_codex_gumiho"),
		func(): _scene.select("bangsangsi"), _shot.bind("07_codex_bangsangsi"),
		func(): _stage("stage_25"); _open("res://scenes/loadout.tscn"), _shot.bind("08_loadout"),
		func(): _root("SaveManager").data["seen_intros"] = []; _stage("stage_22"); _open("res://scenes/battle.tscn"), _shot.bind("09_intro"),
		func(): _close_intro(); _scene.hud.show_card_info("deumeu"), _shot.bind("10_info_tip"),
		func(): _scene.hud.hide_info(); _scene.sim.result = BattleSim.Result.LOST; _scene.sim.battle_ended.emit(false, 2), _wait_frames.bind(60), _shot.bind("11_lose"),
		func(): _stage("stage_10"); _open("res://scenes/battle.tscn"), func(): _close_intro(); _scene.sim.result = BattleSim.Result.WON; _scene.sim.battle_ended.emit(true, -1), _wait_frames.bind(60), _shot.bind("12_win"),
		func(): _root("Store").force_trial = true; _root("SaveManager").data["full_unlocked"] = false; _open("res://scenes/stage_select.tscn"), func(): _scene.open_purchase(), _shot.bind("13_purchase"),
		func(): _root("Store").force_trial = false; _open("res://scenes/ending.tscn"), _shot.bind("14_ending_yard"),
		func(): _scene.go_to_step(_scene.steps.size() - 3), _shot.bind("15_ending_closing"),
		func(): _scene.go_to_step(_scene.steps.size() - 2), _wait_frames.bind(200), _shot.bind("16_ending_credits"),
		func(): _open("res://scenes/battle.tscn"), func(): _close_intro(), _wait_frames.bind(30), _shot.bind("17_battle_hud"),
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
	for id in _root("DataDB").stage_order:
		sm.data["cleared_stages"].append(id)
		sm.data["stars"][id] = [true, true, id.ends_with("5")]
	for id in _root("DataDB").spirits:
		sm.data["met_spirits"].append(id)
	sm.data["lessons_done"] = ["jangseung"]


func _stage(id: String) -> void:
	var gs := _root("GameState")
	gs.current_stage_id = id
	var st: Dictionary = _root("DataDB").stages[id]
	gs.selected_cards = PackedStringArray(DataLoader.recommend_loadout(st, _root("DataDB").guardians, _root("DataDB").spirits, int(_root("DataDB").balance["loadout_max"])))


func _close_intro() -> void:
	if _scene.get("intro") != null and is_instance_valid(_scene.intro):
		for c in _scene.intro.find_children("*", "Button", true, false):
			c.pressed.emit()


func _open(path: String) -> void:
	if _scene != null and is_instance_valid(_scene):
		_scene.queue_free()
	paused = false
	_scene = load(path).instantiate()
	root.add_child(_scene)
	_wait = 40


func _wait_frames(n: int) -> void:
	_wait = n


func _shot(name: String) -> void:
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))


func _finish() -> void:
	var sm := _root("SaveManager")
	if FileAccess.file_exists(TEMP_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEMP_SAVE))
	sm.save_path = sm.DEFAULT_PATH
	quit()


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame < 5:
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
