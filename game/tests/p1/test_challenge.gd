extends GutTest
## QA: challenge_opens_with_stars — 마당마다 도전 판이 하나 있고 차례(stage_order)·별 합계에는 없으며,
## 그 마당을 모두 지키고 그 마당 별을 stars_required개 모으면 열리고, 이겨도 새 수호물·별 없이 "도전" 결과 창이 나오며,
## 마당 고르기 위쪽 띠로 보이고(잠김/열림/이김) 칸·화면과 겹치지 않는다. 2026-11-26

const TEST_SAVE := "user://test_challenge_save.json"
var _orig_path := ""


func before_each() -> void:
	_orig_path = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_remove_save()
	SaveManager.load_save()
	GameState.clear()


func after_each() -> void:
	_remove_save()
	SaveManager.save_path = _orig_path
	SaveManager.load_save()


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _yard_stages(yard: String) -> Array:
	return DataDB.stage_order.filter(func(id): return str(DataDB.get_stage(id).get("yard", "folk")) == yard)


## 그 마당 판을 모두 지키고 별을 n개(앞 판부터 3개씩) 받은 상태로.
func _clear_yard(yard: String, stars: int) -> void:
	for id in _yard_stages(yard):
		SaveManager.mark_cleared(id)
		var k := mini(3, stars)
		stars -= k
		SaveManager.record_stars(id, [k >= 1, k >= 2, k >= 3])


func test_one_challenge_per_yard_outside_order() -> void:
	assert_eq(DataDB.challenge_order.size(), 3)
	assert_eq(DataDB.stage_order.size(), 30, "차례(다음 마당·별 합계)에는 없음")
	for y in ["folk", "shrine", "palace"]:
		var id := DataDB.challenge_of_yard(y)
		assert_ne(id, "", "%s 도전 판" % y)
		assert_false(DataDB.stage_order.has(id))
		assert_eq(DataDB.next_stage_id(_yard_stages(y)[-1]) == "", y == "palace", "마지막 판 판정은 그대로")
	# 카드: 그 마당 마지막 판까지 열린 수호물 전부
	assert_eq(DataDB.get_stage("challenge_02")["cards"], DataDB.get_stage("stage_20")["cards"])
	# 추천을 적어 둔 판은 그것부터
	var rec := DataLoader.recommend_loadout(DataDB.get_stage("challenge_03"), DataDB.guardians, DataDB.spirits, int(DataDB.balance["loadout_max"]))
	assert_true(rec.has("jangseung") and rec.has("cheoyong"), "적어 둔 추천(벽·처용탈)")
	assert_eq(IntroCard.entries_for("challenge_03", DataDB.get_stage("challenge_03"), DataDB.all, "stage_01"), [], "도전 판엔 소개 없음")


func test_opens_with_yard_cleared_and_stars() -> void:
	var id := DataDB.challenge_of_yard("folk")
	var need := int(DataDB.get_stage(id)["challenge"]["stars_required"])
	assert_false(GameState.challenge_open(id), "처음엔 잠김")
	_clear_yard("folk", need - 1)
	assert_false(GameState.challenge_open(id), "별이 하나 모자라면 잠김")
	SaveManager.record_stars(_yard_stages("folk")[-1], [true, true, true])
	assert_gte(GameState.yard_stars("folk").x, need)
	assert_true(GameState.challenge_open(id), "마당을 모두 지키고 별을 모으면 열림")
	SaveManager.data["cleared_stages"].erase(_yard_stages("folk")[-1])
	assert_false(GameState.challenge_open(id), "마지막 판을 안 지켰으면 잠김")


func test_win_gives_no_stars_or_unlocks() -> void:
	GameState.current_stage_id = "challenge_01"
	GameState.selected_cards = PackedStringArray(DataDB.get_stage("challenge_01")["cards"])
	var before := SaveManager.total_stars()
	var battle: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)
	assert_null(battle.intro, "소개 카드 없음")
	battle.sim.result = BattleSim.Result.WON
	battle.sim.battle_ended.emit(true, -1)
	await wait_seconds(1.0)
	assert_eq(battle.hud.result_kind, "challenge")
	assert_true(SaveManager.is_cleared("challenge_01"))
	assert_eq(SaveManager.total_stars(), before, "별 합계 그대로")
	assert_true(battle.hud.result_stars.is_empty(), "별 줄 없음")


func test_banner_states_and_layout() -> void:
	var s: Control = load("res://scenes/stage_select.tscn").instantiate()
	add_child_autofree(s)
	await wait_process_frames(2)
	s.show_yard("folk")
	await wait_process_frames(2)
	assert_not_null(s.challenge_banner)
	assert_true(s.challenge_banner.disabled, "잠김")
	var vp: Vector2 = s.get_viewport_rect().size
	var r: Rect2 = s.challenge_banner.get_global_rect()
	assert_true(Rect2(Vector2.ZERO, vp).encloses(r), "화면 안")
	for id in s.slots:
		assert_false(r.intersects(s.slots[id].get_global_rect()), "마당 칸과 안 겹침")
	for k in s.tabs:
		assert_false(r.intersects(s.tabs[k].get_global_rect()), "탭과 안 겹침")
	_clear_yard("folk", 30)
	s.show_yard("folk")
	await wait_process_frames(2)
	assert_false(s.challenge_banner.disabled, "열림")
