extends GutTest
## 스테이지 진행: 카드 해금, 다음 스테이지, 저장된 클리어로 열림.

const TEST_SAVE := "user://test_save.json"
var _orig_path := ""


func before_each() -> void:
	_orig_path = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	SaveManager.load_save()


func after_each() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	SaveManager.save_path = _orig_path
	SaveManager.load_save()


func test_cards_follow_unlock_stage() -> void:
	var defs := DataLoader.load_all()
	for id in defs["stage_order"]:
		var n := DataLoader.stage_number(id)
		for card in defs["stages"][id]["cards"]:
			assert_lte(int(defs["guardians"][card]["unlock_stage"]), n, "%s에 아직 안 열린 %s" % [id, card])
	assert_false(defs["stages"]["stage_01"]["cards"].has("jangseung"), "장승은 1스테이지에 없음")
	assert_true(defs["stages"]["stage_02"]["cards"].has("jangseung"), "장승은 2스테이지부터")
	assert_eq(DataLoader.unlocks_after(1, defs["guardians"]), ["jangseung"])


func test_spirit_first_stage_matches_data() -> void:
	var defs := DataLoader.load_all()
	for id in defs["stage_order"]:
		var n := DataLoader.stage_number(id)
		for ev in defs["stages"][id]["spawns"]:
			assert_lte(int(defs["spirits"][ev["spirit"]]["first_stage"]), n, "%s에 너무 일찍 나온 %s" % [id, ev["spirit"]])


func test_clearing_opens_next_stage_and_persists() -> void:
	var order := DataDB.stage_order
	assert_true(SaveManager.is_unlocked(order[0], order))
	assert_false(SaveManager.is_unlocked(order[1], order), "처음엔 2스테이지 잠김")
	SaveManager.mark_cleared(order[0])
	assert_true(SaveManager.is_unlocked(order[1], order))
	SaveManager.load_save()  # 다시 읽어도 남아 있어야 함
	assert_true(SaveManager.is_cleared(order[0]), "저장 파일에 남음")
	assert_eq(DataDB.next_stage_id(order[0]), order[1])
	assert_eq(DataDB.next_stage_id(order[-1]), "")


func test_idle_player_loses_every_stage() -> void:
	for id in DataDB.stage_order:
		var sim := SimFactory.make_stage(id)
		while sim.result == BattleSim.Result.PLAYING and sim.time_sec < 900.0:
			sim.tick()
		assert_eq(sim.result, BattleSim.Result.LOST, "%s: 아무것도 안 해도 이기면 안 됨" % id)


## QA: next_stage_brings_new_cards — 결과 창의 "다음 마당"으로 넘어가도 마당 고르기에서 들어갈 때와 똑같이
## 그 스테이지 카드(새로 열린 것 포함)를 들고 가고, 카드가 많은 판은 출진 준비를 거친다.
## (2026-11-11 사용자: "1스테이지 클리어하고 … 다음 스테이지 가니깐 장승 이 없다, 다시 스테이지화면으로 돌아오고 2스테이지 들어가니간 장승 있고")
func _battle_on(stage_id: String) -> Node2D:
	SaveManager.data["tutorial_done"] = true
	for id in DataDB.spirits.keys() + DataDB.guardians.keys():
		if not SaveManager.data["seen_intros"].has(id):
			SaveManager.data["seen_intros"].append(id)   # 소개 카드 없이
	GameState.clear()
	GameState.begin_stage(stage_id)
	var b: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	return b


func test_next_button_brings_newly_unlocked_card() -> void:
	var went := []
	SceneFader.change_fn = func(path: String): went.append(path)
	var b := await _battle_on("stage_01")
	assert_false(Array(GameState.selected_cards).has("jangseung"), "1판엔 장승 없음")
	b._go_next()
	await wait_seconds(0.6)
	SceneFader.change_fn = SceneFader._change_scene
	assert_eq(went, [GameState.BATTLE_SCENE], "바로 전투로")
	assert_eq(GameState.current_stage_id, "stage_02")
	assert_eq(Array(GameState.selected_cards), DataDB.get_stage("stage_02")["cards"], "2판 카드 전부")
	assert_true(Array(GameState.selected_cards).has("jangseung"), "새로 받은 장승을 들고 감")
	# 실제로 뜨는 2판의 카드바에도 장승이 있음
	var b2: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b2)
	await wait_process_frames(2)
	assert_true(b2.sim.stage["cards"].has("jangseung"), "2판 카드바에 장승")
	GameState.clear()


func test_next_button_goes_through_loadout_on_big_stages() -> void:
	var mx := int(DataDB.balance["loadout_max"])
	var prev := ""
	var big := ""
	for i in range(1, DataDB.stage_order.size()):
		if DataDB.get_stage(DataDB.stage_order[i])["cards"].size() > mx:
			prev = DataDB.stage_order[i - 1]
			big = DataDB.stage_order[i]
			break
	assert_ne(big, "", "카드가 많은 판이 있음")
	var went := []
	SceneFader.change_fn = func(path: String): went.append(path)
	var b := await _battle_on(prev)
	b._go_next()
	await wait_seconds(0.6)
	SceneFader.change_fn = SceneFader._change_scene
	assert_eq(went, [GameState.LOADOUT_SCENE], "%s → %s: 출진 준비부터" % [prev, big])
	assert_eq(GameState.current_stage_id, big)
	assert_true(GameState.selected_cards.is_empty(), "앞 판 카드를 들고 가지 않음(출진 준비에서 고름)")
	GameState.clear()


## 스테이지에 들어가는 길은 GameState.begin_stage 하나뿐(따로 스테이지 id만 바꾸면 같은 실수가 다시 남).
func test_only_begin_stage_sets_current_stage() -> void:
	for path in ["res://scenes/battle.gd", "res://scenes/stage_select.gd", "res://scenes/loadout.gd", "res://scenes/main_menu.gd", "res://view/hud.gd"]:
		var src := FileAccess.get_file_as_string(path)
		var re := RegEx.new()
		re.compile("GameState\\.current_stage_id\\s*=[^=]")   # 대입만(== 비교는 괜찮음)
		assert_null(re.search(src), "%s가 스테이지 id를 직접 바꿈" % path)
