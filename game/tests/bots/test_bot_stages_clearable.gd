extends GutTest
## QA: bot_stage_XX_clearable — 플레이어 조작만 쓰는 봇이 각 스테이지를 깰 수 있다(시드 3개).
## 결과는 tests/bots/results.csv에 날짜와 함께 누적한다.


func test_bot_stage_01_clearable() -> void:
	_check("stage_01")


func test_bot_stage_02_clearable() -> void:
	_check("stage_02")


func test_bot_stage_03_clearable() -> void:
	_check("stage_03")


func test_bot_stage_04_clearable() -> void:
	_check("stage_04")


func test_bot_stage_05_clearable() -> void:
	_check("stage_05")


func test_bot_stage_06_clearable() -> void:
	_check("stage_06")


func test_bot_stage_07_clearable() -> void:
	_check("stage_07")


func test_bot_stage_08_clearable() -> void:
	_check("stage_08")


func test_bot_stage_09_clearable() -> void:
	_check("stage_09")


func test_bot_stage_10_clearable() -> void:
	_check("stage_10")


func test_bot_stage_11_clearable() -> void:
	_check("stage_11")


func test_bot_stage_12_clearable() -> void:
	_check("stage_12")


func test_bot_stage_13_clearable() -> void:
	_check("stage_13")


func test_bot_stage_14_clearable() -> void:
	_check("stage_14")


func test_bot_stage_15_clearable() -> void:
	_check("stage_15")


func test_bot_stage_16_clearable() -> void:
	_check("stage_16")


func test_bot_stage_17_clearable() -> void:
	_check("stage_17")


func test_bot_stage_18_clearable() -> void:
	_check("stage_18")


func test_bot_stage_19_clearable() -> void:
	_check("stage_19")


func test_bot_stage_20_clearable() -> void:
	_check("stage_20")


func test_every_stage_has_bot_test() -> void:
	var defs := DataLoader.load_all()
	for id in defs["stage_order"]:
		assert_true(has_method("test_bot_%s_clearable" % id), "%s 봇 테스트 없음" % id)


func _check(stage_id: String) -> void:
	for r in BotRunner.run_stage(stage_id):
		assert_true(r["cleared"], "%s seed %d: 봇이 못 깸 %s" % [stage_id, r["seed"], r])
