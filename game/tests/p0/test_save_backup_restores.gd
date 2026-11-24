extends GutTest
## QA: save_backup_restores — 저장할 때마다 바로 앞 저장본(.bak)을 남기고, 저장 파일이 깨지거나 비거나 반쯤 쓰였으면
## (바꿔치기 도중 꺼짐 → 다 쓴 .tmp) → .bak 순서로 되살려 다시 저장한다. 다 깨졌으면 기본값. 예전 저장(하던 판 없음)도 읽힌다.

const TEST_SAVE := "user://test_backup_save.json"
var _orig := ""


func before_each() -> void:
	_orig = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_rm()


func after_each() -> void:
	_rm()
	SaveManager.save_path = _orig
	SaveManager.load_save()


func _rm() -> void:
	for s in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(TEST_SAVE + s):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE + s))


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _save_with(cleared: Array) -> void:
	SaveManager.load_save()
	SaveManager.data["cleared_stages"] = cleared
	SaveManager.save()


func test_save_backup_restores() -> void:
	_save_with(["stage_01"])
	_save_with(["stage_01", "stage_02"])
	assert_true(FileAccess.file_exists(TEST_SAVE + ".bak"), "앞 저장본이 남음")
	assert_false(FileAccess.file_exists(TEST_SAVE + ".tmp"), "임시 파일은 남지 않음")
	SaveManager.load_save()
	assert_eq(SaveManager.restored_from, "", "멀쩡하면 저장 파일 그대로")
	assert_true(SaveManager.is_cleared("stage_02"))

	for broken in ["", "{\"cleared_stages\": [\"stage_0", "\u0000\u0000\u0000"]:
		_write(TEST_SAVE, broken)   # 빈 파일·반쯤 쓴 파일·쓰레기
		SaveManager.load_save()
		assert_eq(SaveManager.restored_from, ".bak", "깨진 저장(%d바이트)은 백업에서" % broken.length())
		assert_true(SaveManager.is_cleared("stage_01"), "백업 내용으로 시작")
		assert_true(SaveManager._read(TEST_SAVE) is Dictionary, "되살린 내용을 저장 파일에 다시 씀")


func test_finished_tmp_wins_over_backup() -> void:
	_save_with(["stage_01"])
	# 바꿔치기 도중 꺼짐: 저장 파일은 이미 .bak으로 옮겨졌고 다 쓴 .tmp만 있음
	DirAccess.rename_absolute(ProjectSettings.globalize_path(TEST_SAVE), ProjectSettings.globalize_path(TEST_SAVE + ".bak"))
	_write(TEST_SAVE + ".tmp", JSON.stringify({"cleared_stages": ["stage_01", "stage_02", "stage_03"]}))
	SaveManager.load_save()
	assert_eq(SaveManager.restored_from, ".tmp")
	assert_true(SaveManager.is_cleared("stage_03"), "더 새로운 다 쓴 임시 파일을 씀")


func test_all_broken_falls_back_to_default() -> void:
	_write(TEST_SAVE, "{")
	_write(TEST_SAVE + ".bak", "")
	SaveManager.load_save()
	assert_eq(SaveManager.data["cleared_stages"], [], "모두 깨지면 기본값")
	assert_true(SaveManager.get_in_progress(DataDB.stage_order).is_empty())


func test_old_save_without_in_progress() -> void:
	_write(TEST_SAVE, JSON.stringify({"cleared_stages": ["stage_01"], "tutorial_done": true}))
	SaveManager.load_save()
	assert_true(SaveManager.get_in_progress(DataDB.stage_order).is_empty(), "예전 저장엔 하던 판 없음")
	SaveManager.clear_in_progress()   # 없는데 지워도 괜찮음
	assert_true(SaveManager.is_cleared("stage_01"))
