extends GutTest
## 담장 칸 돌담(2026-11-08 비상 부적을 뺀 뒤 휑해진 자리): 돌은 담장 영역 안에만, 마당(칸)을 가리지 않고,
## 줄마다 돌이 대부분을 채우며(큰 구멍 없음), 그릴 때마다 같은 모양이다.

func _lay(vp: Vector2) -> BattleLayout:
	return BattleLayout.new(DataDB.layout, int(DataDB.balance["grid"]["rows"]), int(DataDB.balance["grid"]["cols"]), vp, 0.0)


func test_stones_inside_wall_and_clear_of_yard() -> void:
	for vp in [Vector2(1920, 1080), Vector2(2340, 1080), Vector2(1920, 1440)]:
		var lay := _lay(vp)
		var rect := BattleView.stone_wall_rect(lay)
		assert_lte(rect.end.x, lay.grid_rect().position.x + 0.5, "%s 돌담이 마당을 안 가림" % vp)
		assert_almost_eq(rect.end.y, vp.y, 0.5, "%s 화면 아래까지" % vp)
		for st in BattleView.stone_layout(rect, DataDB.layout["scene"]["stone_wall"]):
			var r: Rect2 = st[0]
			assert_true(rect.encloses(r), "%s 돌이 담장 밖으로 나감 %s" % [vp, r])


func test_rows_mostly_filled_and_stable() -> void:
	var lay := _lay(Vector2(1920, 1080))
	var rect := BattleView.stone_wall_rect(lay)
	var cfg: Dictionary = DataDB.layout["scene"]["stone_wall"]
	var stones := BattleView.stone_layout(rect, cfg)
	assert_eq(stones, BattleView.stone_layout(rect, cfg), "늘 같은 모양")
	var by_row := {}
	for st in stones:
		var r: Rect2 = st[0]
		var key := int((r.position.y - rect.position.y) / float(cfg["row_px"]))
		by_row[key] = by_row.get(key, 0.0) + r.size.x
	for key in by_row:
		assert_gte(by_row[key], rect.size.x * 0.7, "%d번째 돌 줄이 너무 비었음" % key)


## QA: wall_skin_seamless — 돌담 그림이 있으면 담 폭에 맞춰 위에서 화면 아래까지 빈틈 없이 되풀이하고(위·아래 끝이 맞음),
## 그림은 판을 그리기 전에 미리 불러 둔다(그릴 때 불러 하얗게 나온 실수, 2026-11-10).
func test_wall_tiles_cover_wall() -> void:
	for vp in [Vector2(1920, 1080), Vector2(1920, 1440)]:
		var rect := BattleView.stone_wall_rect(_lay(vp))
		var tiles := BattleView.wall_tiles(rect, Vector2(144, 1368))
		assert_gt(tiles.size(), 0)
		assert_eq(tiles[0].position.y, rect.position.y)
		for i in tiles.size():
			assert_almost_eq(tiles[i].size.x, rect.size.x, 0.01, "담 폭에 맞춤")
			if i > 0:
				assert_almost_eq(tiles[i].position.y, tiles[i - 1].end.y, 0.01, "빈틈 없이 이어짐")
		assert_gte(tiles[-1].end.y, rect.end.y, "%s 화면 아래까지" % vp)


func test_wall_texture_loaded_and_seamless() -> void:
	var path: String = DataDB.layout["scene"]["stone_wall"]["texture"]
	assert_true(ResourceLoader.exists(path))
	GameState.clear()
	GameState.current_stage_id = "stage_02"
	SaveManager.data["tutorial_done"] = true
	var b: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(1)
	assert_not_null(b.view._wall_texture, "판을 그리기 전에 미리 불러 둠")
	var img: Image = b.view._wall_texture.get_image()
	if img.is_compressed():
		img.decompress()
	var h := img.get_height()
	var worst := 0.0
	for x in img.get_width():
		var a := img.get_pixel(x, 0)
		var c := img.get_pixel(x, h - 1)
		worst = maxf(worst, maxf(absf(a.r - c.r), maxf(absf(a.g - c.g), absf(a.b - c.b))))
	assert_lt(worst, 0.1, "위·아래 끝이 같아 이어도 이음매가 안 보임")
