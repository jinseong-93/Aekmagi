extends SceneTree
## 화면 확인용: 전투 씬을 띄우고 봇(플레이어 조작만)이 플레이하게 한 뒤, 정해진 게임 시각에 스크린샷을 저장.
## 실행(저장소 루트): xvfb-run -a GODOT --path game -s res://tests/screens/capture_battle.gd -- <저장폴더> [lose] [stage_XX]
## "lose"를 주면 봇이 아무것도 안 해서 패배 화면을 찍는다. 게임 판정은 바꾸지 않는다.

const SHOT_TIMES := [6.0, 40.0, 120.0, 192.0, 215.0]

var _out := "user://shots"
var _lose := false
var _battle: Node
var _bot: StageBot
var _shot_index := 0
var _end_frames := -1


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	_lose = args.has("lose")
	for a in args:
		if a.begins_with("stage_"):
			root.get_node("GameState").current_stage_id = a  # -s 스크립트에선 autoload 이름을 바로 못 씀
	DirAccess.make_dir_recursive_absolute(_out)
	Engine.time_scale = 4.0
	_battle = load("res://scenes/battle.tscn").instantiate()
	root.add_child(_battle)
	if _lose:
		Engine.time_scale = 6.0


func _process(_delta: float) -> bool:
	var sim: BattleSim = _battle.sim
	if sim == null:
		return false
	if _bot == null:
		_bot = StageBot.new(sim)
	if not _lose and sim.result == BattleSim.Result.PLAYING:
		_bot.step()
		# 봇이 카드를 고르는 순간을 한 장 보여 주려고 첫 사진 직전에 해태 카드를 선택 상태로 둔다.
		if _shot_index == 0 and sim.time_sec > SHOT_TIMES[0] - 0.5:
			_battle._select(_battle.sim.stage["cards"][-1])
	if _shot_index < SHOT_TIMES.size() and sim.time_sec >= SHOT_TIMES[_shot_index] and sim.result == BattleSim.Result.PLAYING:
		_save("t%03d" % int(SHOT_TIMES[_shot_index]))
		_shot_index += 1
		if _shot_index == 1:
			_battle._select("")
	if sim.result != BattleSim.Result.PLAYING:
		if _end_frames < 0:
			_end_frames = 0
			Engine.time_scale = 1.0
		_end_frames += 1
		if _end_frames == 70:   # 결과 패널 등장 연출이 끝난 뒤
			_save("end_" + ("won" if sim.result == BattleSim.Result.WON else "lost"))
			print("capture: result=%s time=%.1f" % [sim.result, sim.time_sec])
			return true
	return false


func _save(name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_png(_out.path_join(name + ".png"))
	print("capture: ", name)
