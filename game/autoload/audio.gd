extends Node
## 효과음 재생 창구. 소리는 assets/sfx/<이름>.ogg 또는 .wav — 파일만 바꿔 넣으면 소리가 바뀐다.
## 이름별 음량·최소 간격·동시 재생 수·음높이 흔들림은 data/audio.json.
## 자주 나는 소리(쏘기·명중)가 쌓여 시끄럽지 않게 간격과 동시 재생 수를 제한한다.
## 파일이나 설정이 없으면 조용히 넘어간다(소리 작업이 개발을 막지 않게).

const SFX_DIR := "res://assets/sfx"
const BUS := "SFX"

var _cfg: Dictionary = {}
var _streams: Dictionary = {}       # 이름 → AudioStream (없으면 null)
var _last_play: Dictionary = {}     # 이름 → 마지막 재생 시각(초, 실제 시간)
var _players: Array[AudioStreamPlayer] = []
var _rng := RandomNumberGenerator.new()   # 화면·소리 전용(게임 결과와 무관)


func _ready() -> void:
	var errors := PackedStringArray()
	var data: Variant = DataLoader.load_json("res://data/audio.json", errors)
	_cfg = data if data is Dictionary else {}
	if AudioServer.get_bus_index(BUS) < 0:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, BUS)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(BUS), float(_cfg.get("sfx_bus_db", 0.0)))
	# 설정(효과음 끄기): 채널째 음소거 → 울리던 소리도 바로 멈춤
	apply_settings()
	SaveManager.settings_changed.connect(apply_settings)


func apply_settings() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(BUS), not SaveManager.get_setting("sfx"))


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
