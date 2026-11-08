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
