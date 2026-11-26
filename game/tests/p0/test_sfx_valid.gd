extends GutTest
## QA: sfx_valid — 코드·데이터가 부르는 효과음 이름은 모두 data/audio.json에 있고, 파일(.ogg/.wav)도 있다.
## 자주 나는 소리는 최소 간격 안에 다시 울리지 않는다.

const SFX_DIR := "res://assets/sfx"


func _audio_cfg() -> Dictionary:
	return DataLoader.load_json("res://data/audio.json")


func _code_sfx_names() -> Array:
	var names := []
	var re := RegEx.create_from_string("play_sfx\\(\\s*\"([a-z_]+)\"")
	for dir in ["res://view", "res://scenes"]:
		for file in DirAccess.get_files_at(dir):
			if file.get_extension() != "gd":
				continue
			var text := FileAccess.get_file_as_string(dir.path_join(file))
			for m in re.search_all(text):
				names.append(m.get_string(1))
	# "a" if 조건 else "b" 처럼 문자열 두 개가 함께 쓰인 곳
	for dir in ["res://view", "res://scenes"]:
		for file in DirAccess.get_files_at(dir):
			if file.get_extension() != "gd":
				continue
			var text := FileAccess.get_file_as_string(dir.path_join(file))
			for m in RegEx.create_from_string("play_sfx\\(\"([a-z_]+)\" if .+ else \"([a-z_]+)\"\\)").search_all(text):
				names.append(m.get_string(1))
				names.append(m.get_string(2))
	return names


func test_sfx_valid() -> void:
	var sfx: Dictionary = _audio_cfg()["sfx"]
	var used := _code_sfx_names()
	assert_gt(used.size(), 10, "코드에서 부르는 소리를 찾았음")
	for name in used:
		assert_true(sfx.has(name), "코드가 부르는 '%s'가 audio.json에 없음" % name)
	for id in DataDB.spirits:
		if DataDB.spirits[id].has("spawn_sfx"):
			assert_true(sfx.has(DataDB.spirits[id]["spawn_sfx"]), "%s.spawn_sfx 없음" % id)
	for name in sfx:
		var ok := ResourceLoader.exists(SFX_DIR.path_join(name + ".ogg")) or ResourceLoader.exists(SFX_DIR.path_join(name + ".wav"))
		assert_true(ok, "소리 파일 없음: %s" % name)


func test_unknown_sfx_is_silent() -> void:
	assert_false(Audio.play_sfx("no_such_sound"), "없는 소리는 조용히 넘어감")


func test_frequent_sfx_respects_min_interval() -> void:
	Audio._last_play.erase("shoot")
	assert_true(Audio.play_sfx("shoot"), "첫 번째는 울림")
	assert_false(Audio.play_sfx("shoot"), "최소 간격 안에 다시 부르면 안 울림")


## 마당 2·3 사건은 그림 연출만 있고 소리가 빠져 있었음(2026-11-26) — 사건마다 소리가 붙어 있어야 한다.
func test_yard_events_have_sound() -> void:
	var text := FileAccess.get_file_as_string("res://view/battle_view.gd")
	for sig in ["thorns_pricked", "spirit_stunned", "salt_thrown", "talisman_stolen", "spirit_hopped",
			"spirit_revealed", "fire_breathed", "mirror_scared", "guardian_sick_changed", "ward_repelled", "heads_shed"]:
		var re := RegEx.create_from_string("sim\\." + sig + "\\.connect\\(func[^\\n]*play_sfx\\(\"([a-z_]+)\"")
		var m := re.search(text)
		assert_not_null(m, "%s에 소리가 없음" % sig)
		if m:
			assert_true(_audio_cfg()["sfx"].has(m.get_string(1)), "%s 소리 '%s'가 audio.json에 없음" % [sig, m.get_string(1)])
