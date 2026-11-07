extends Node
## 효과음·배경음 재생 창구. 소리 파일은 assets/sfx/에 넣고 이름으로 부른다.
## 파일이 아직 없으면 조용히 넘어간다(소리 작업이 개발을 막지 않게).

const SFX_DIR := "res://assets/sfx"

var _player_pool: Array[AudioStreamPlayer] = []


func play_sfx(sfx_name: String) -> void:
	var path := SFX_DIR.path_join(sfx_name + ".ogg")
	if not ResourceLoader.exists(path):
		return
	var player := _get_free_player()
	player.stream = load(path)
	player.play()


func _get_free_player() -> AudioStreamPlayer:
	for p in _player_pool:
		if not p.playing:
			return p
	var p := AudioStreamPlayer.new()
	add_child(p)
	_player_pool.append(p)
	return p
