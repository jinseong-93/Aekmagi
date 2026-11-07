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
