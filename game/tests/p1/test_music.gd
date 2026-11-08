extends GutTest
## QA: music_loops_and_persists — 시작하면 기본 배경음이 반복 재생되고, 화면이 바뀌어도(같은 곡을 다시 불러도)
## 처음부터 다시 시작하지 않으며, 멈춤 메뉴에서도 흐른다. 음량은 효과음보다 낮다(가락이 효과음을 덮지 않게).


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
