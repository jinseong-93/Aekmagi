extends Node
## 효과음·배경음 재생 창구. 배경음은 assets/music/<이름>.ogg 한 곡을 화면이 바뀌어도 끊지 않고 반복한다(이 노드가 계속 살아 있으므로).
## 효과음 재생 창구. 소리는 assets/sfx/<이름>.ogg 또는 .wav — 파일만 바꿔 넣으면 소리가 바뀐다.
## 이름별 음량·최소 간격·동시 재생 수·음높이 흔들림은 data/audio.json.
## 자주 나는 소리(쏘기·명중)가 쌓여 시끄럽지 않게 간격과 동시 재생 수를 제한한다.
## 파일이나 설정이 없으면 조용히 넘어간다(소리 작업이 개발을 막지 않게).

const SFX_DIR := "res://assets/sfx"
const BUS := "SFX"
const MUSIC_DIR := "res://assets/music"
const MUSIC_BUS := "Music"
const SILENT_DB := -60.0

var _cfg: Dictionary = {}
var _streams: Dictionary = {}       # 이름 → AudioStream (없으면 null)
var _last_play: Dictionary = {}     # 이름 → 마지막 재생 시각(초, 실제 시간)
var _players: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()   # 화면·소리 전용(게임 결과와 무관)
var music_player: AudioStreamPlayer
var music_name := ""
var _music_fading: AudioStreamPlayer   # 넘어갈 때 줄어드는 앞 곡
var _fade_tween: Tween


func _ready() -> void:
	var errors := PackedStringArray()
	var data: Variant = DataLoader.load_json("res://data/audio.json", errors)
	_cfg = data if data is Dictionary else {}
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), float(_cfg.get("sfx_bus_db", 0.0)))
	if AudioServer.get_bus_index(MUSIC_BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, MUSIC_BUS)
	music_player = _make_music_player()
	_music_fading = _make_music_player()
	# 설정(효과음 끄기): 채널째 음소거 → 울리던 소리도 바로 멈춤
	apply_settings()
	SaveManager.settings_changed.connect(apply_settings)
	# 시작하자마자 기본 곡(data/audio.json music.autoplay). 파일이 없으면 조용히 넘어감
	var m: Dictionary = _cfg.get("music", {})
	if m.get("autoplay", "") != "":
		play_music(m["autoplay"])


func apply_settings() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS), not SaveManager.get_setting("sfx"))
	AudioServer.set_bus_mute(AudioServer.get_bus_index(MUSIC_BUS), not SaveManager.get_setting("music"))


func _make_music_player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = MUSIC_BUS
	p.process_mode = Node.PROCESS_MODE_ALWAYS   # 잠깐 멈춤 메뉴에서도 음악은 흐름
	add_child(p)
	return p


## 배경음 틀기(이미 그 곡이면 그대로 — 화면이 바뀌어도 처음부터 다시 안 함). 반복 재생.
## fade_sec > 0이면 앞 곡을 줄이며 새 곡을 키움(겹쳐 넘어가기). 실제 시간으로(멈춤·슬로모션과 무관).
func play_music(track: String, fade_sec: float = 0.0) -> bool:
	if track == music_name and music_player.playing:
		return true
	var c: Dictionary = _cfg.get("music", {}).get("tracks", {}).get(track, {})
	var path := MUSIC_DIR.path_join(track + ".ogg")
	if c.is_empty() or not ResourceLoader.exists(path):
		return false
	var s: AudioStream = load(path)
	if s is AudioStreamOggVorbis:
		s.loop = true
	var target := float(c["volume_db"])
	if _fade_tween:
		_fade_tween.kill()
	_music_fading.stop()
	if fade_sec > 0.0 and music_player.playing:
		# 지금 곡을 줄어드는 쪽으로 넘기고, 새 곡은 아주 작게 시작해 키움
		var old := music_player
		music_player = _music_fading
		_music_fading = old
		music_player.stream = s
		music_player.volume_db = SILENT_DB
		music_player.play()
		_fade_tween = music_player.create_tween().set_parallel().set_ignore_time_scale(true)
		_fade_tween.tween_property(music_player, "volume_db", target, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_fade_tween.tween_property(_music_fading, "volume_db", SILENT_DB, fade_sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		_fade_tween.chain().tween_callback(_music_fading.stop)
	else:
		music_player.stream = s
		music_player.volume_db = target
		music_player.play()
	music_name = track
	return true


## data/audio.json music의 이름표(autoplay·tense·boss)로 곡 틀기.
## yard를 주면 그 마당 곡(music.yards.<yard>.<role>)을 먼저 찾고, 없으면 공통 곡(2026-11-26 마당마다 곡).
func play_music_role(role: String, yard: String = "") -> bool:
	return play_music(music_for(role, yard), float(_cfg.get("music", {}).get("crossfade_sec", 0.0)))


func music_for(role: String, yard: String = "") -> String:
	var m: Dictionary = _cfg.get("music", {})
	var y: Dictionary = m.get("yards", {}).get(yard, {})
	return str(y.get(role, m.get(role, "")))


func is_music_muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(MUSIC_BUS))


func is_muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(BUS))


## 소리 이름 목록(data/audio.json의 sfx).
func sfx_names() -> Array:
	return _cfg.get("sfx", {}).keys()


func play_sfx(sfx_name: String) -> bool:
	var c: Dictionary = _cfg.get("sfx", {}).get(sfx_name, {})
	var stream := _stream(sfx_name)
	if c.is_empty() or stream == null:
		return false
	var now := Time.get_ticks_msec() / 1000.0
	if now - float(_last_play.get(sfx_name, -100.0)) < float(c["min_interval_sec"]):
		return false
	if _playing_count(stream) >= int(c["max_voices"]):
		return false
	var p := _free_player()
	if p == null:
		return false
	_last_play[sfx_name] = now
	p.stream = stream
	p.volume_db = float(c["volume_db"])
	var j := float(c["pitch_jitter"])
	p.pitch_scale = 1.0 + _rng.randf_range(-j, j)
	p.play()
	return true


## 소리 길이(초). 없으면 0. 연출 시점에 소리 끝을 맞출 때 쓴다.
func sfx_length(sfx_name: String) -> float:
	var s := _stream(sfx_name)
	return s.get_length() if s else 0.0


func _stream(sfx_name: String) -> AudioStream:
	if not _streams.has(sfx_name):
		var s: AudioStream = null
		for ext in ["ogg", "wav"]:
			var path := SFX_DIR.path_join(sfx_name + "." + ext)
			if ResourceLoader.exists(path):
				s = load(path)
				break
		_streams[sfx_name] = s
	return _streams[sfx_name]


func _playing_count(stream: AudioStream) -> int:
	var n := 0
	for p in _players:
		if p.playing and p.stream == stream:
			n += 1
	return n


func _free_player() -> AudioStreamPlayer:
	for p in _players:
		if not p.playing:
			return p
	if _players.size() >= int(_cfg.get("max_players", 16)):
		return null
	var p := AudioStreamPlayer.new()
	p.bus = BUS
	add_child(p)
	_players.append(p)
	return p
