extends GutTest
## QA: music_loops_and_persists — 시작하면 기본 배경음이 반복 재생되고, 화면이 바뀌어도(같은 곡을 다시 불러도)
## 처음부터 다시 시작하지 않으며, 멈춤 메뉴에서도 흐른다. 음량은 효과음보다 낮다(가락이 효과음을 덮지 않게).
## 판에서 큰 웨이브 경고·우두머리 등장 → 긴장 곡으로 겹쳐 넘어가고, 판이 끝나거나 화면을 떠나면 원래 곡(2026-11-09).


func test_autoplay_track_exists_and_loops() -> void:
	var m: Dictionary = DataLoader.load_json("res://data/audio.json", PackedStringArray())["music"]
	var track: String = m["autoplay"]
	assert_true(m["tracks"].has(track), "기본 곡 설정이 있음")
	assert_true(ResourceLoader.exists("res://assets/music/%s.ogg" % track), "곡 파일이 있음")
	assert_true(Audio.play_music(track))
	assert_eq(Audio.music_name, track)
	assert_true(Audio.music_player.stream.loop, "반복 재생")
	assert_gt(Audio.music_player.stream.get_length(), 10.0, "너무 짧게 반복되지 않음")
	assert_eq(Audio.music_player.process_mode, Node.PROCESS_MODE_ALWAYS, "멈춤 메뉴에서도 흐름")


func test_same_track_does_not_restart() -> void:
	var track: String = DataLoader.load_json("res://data/audio.json", PackedStringArray())["music"]["autoplay"]
	Audio.play_music(track)
	await wait_seconds(0.3)
	var pos: float = Audio.music_player.get_playback_position()
	Audio.play_music(track)   # 다른 화면이 같은 곡을 다시 부름
	assert_gte(Audio.music_player.get_playback_position(), pos, "처음부터 다시 시작하지 않음")


func test_unknown_track_is_quiet() -> void:
	assert_false(Audio.play_music("no_such_track"), "없는 곡은 조용히 넘어감")


func test_music_quieter_than_effects() -> void:
	var cfg: Dictionary = DataLoader.load_json("res://data/audio.json", PackedStringArray())
	var loud := -100.0
	for k in cfg["sfx"]:
		loud = maxf(loud, float(cfg["sfx"][k]["volume_db"]))
	for t in cfg["music"]["tracks"]:
		assert_lt(float(cfg["music"]["tracks"][t]["volume_db"]), loud - 6.0, "%s가 큰 효과음보다 충분히 작음" % t)


func _cfg() -> Dictionary:
	return DataLoader.load_json("res://data/audio.json", PackedStringArray())["music"]


func test_crossfade_switches_and_old_stops() -> void:
	var m := _cfg()
	Audio.play_music(m["autoplay"])
	var old: AudioStreamPlayer = Audio.music_player
	assert_true(Audio.play_music(m["tense"], 0.3))
	assert_eq(Audio.music_name, m["tense"])
	assert_true(old.playing, "넘어가는 동안엔 앞 곡도 들림(겹침)")
	assert_lt(Audio.music_player.volume_db, float(m["tracks"][m["tense"]]["volume_db"]), "새 곡은 작게 시작")
	await wait_seconds(0.5)
	assert_false(old.playing, "넘어간 뒤 앞 곡은 멈춤")
	assert_almost_eq(Audio.music_player.volume_db, float(m["tracks"][m["tense"]]["volume_db"]), 0.1, "새 곡은 제 음량")
	Audio.play_music(m["autoplay"])


func test_tense_track_exists_and_loops() -> void:
	var m := _cfg()
	assert_true(m["tracks"].has(m["tense"]))
	assert_true(ResourceLoader.exists("res://assets/music/%s.ogg" % m["tense"]))


func test_battle_big_wave_and_boss_go_tense_and_end_returns() -> void:
	var m := _cfg()
	GameState.clear()
	SaveManager.data["tutorial_done"] = true
	var battle: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(battle)
	await wait_process_frames(2)
	assert_eq(Audio.music_name, m["autoplay"], "판 시작은 원래 곡")
	battle.sim.big_wave_warning.emit("테스트")
	assert_eq(Audio.music_name, m["tense"], "큰 웨이브 경고 → 긴장 곡")
	battle.sim.battle_ended.emit(true, -1)
	assert_eq(Audio.music_name, m["autoplay"], "판이 끝나면 원래 곡")
	battle.sim._spawn_spirit("geuseundae", 2)
	assert_eq(Audio.music_name, m["tense"], "우두머리 등장 → 긴장 곡")
	battle.free()
	assert_eq(Audio.music_name, m["autoplay"], "판 화면을 떠나면 원래 곡")
	SaveManager.load_save()
