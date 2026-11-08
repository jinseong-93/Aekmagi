extends GutTest
## UI 조각을 만들 때 트리에 붙지 않고 떠도는 노드(메모리 누수)가 없어야 한다.
## (2026-11-07 거두기 카드에서 실제로 났던 실수를 잡는 테스트)


func test_tool_card_has_no_orphans() -> void:
	var c := CardView.new()
	add_child_autofree(c)
	c.setup_tool(UiStyle.REMOVE_TOOL, "거두기", Vector2(132, 152))
	c.refresh(0.0, true, true)
	assert_no_new_orphans()


func test_guardian_card_has_no_orphans() -> void:
	var defs := DataLoader.load_all()
	var c := CardView.new()
	add_child_autofree(c)
	c.setup("haetae", defs["guardians"]["haetae"], Color.RED, Vector2(132, 152))
	c.refresh(0.5, false, false)
	assert_no_new_orphans()


func test_unit_view_dissolve_frees_itself() -> void:
	var defs := DataLoader.load_all()
	var v := UnitView.new()
	add_child(v)
	v.setup("egg_ghost", "달걀귀신", Color.GRAY, 140.0, true, defs["layout"]["anim"])
	await wait_process_frames(2)
	v.hit()
	v.show_hp(0.5)
	v.show_hp(0.2)
	v.dissolve()
	await wait_seconds(1.2)
	assert_false(is_instance_valid(v), "소멸 연출이 끝나면 스스로 지워짐")
	assert_no_new_orphans()


func test_unit_view_vanish_frees_itself() -> void:
	var defs := DataLoader.load_all()
	var v := UnitView.new()
	add_child(v)
	v.setup("haetae", "해태", Color.RED, 140.0, false, defs["layout"]["anim"])
	v.pop_in()
	v.attack()
	v.vanish()
	await wait_seconds(0.5)
	assert_false(is_instance_valid(v), "퇴장 연출이 끝나면 스스로 지워짐")
	assert_no_new_orphans()


func test_unit_view_shatter_frees_itself() -> void:
	var defs := DataLoader.load_all()
	for dust in [false, true]:
		var v := UnitView.new()
		add_child(v)
		v.setup("jangseung", "장승", Color.BROWN, 140.0, false, defs["layout"]["anim"])
		v.shatter(dust)
		await wait_seconds(1.0)
		assert_false(is_instance_valid(v), "파편·먼지까지 끝나면 스스로 지워짐")
	assert_no_new_orphans()


## 쏠 때 입 번쩍(muzzle)·맞은 자리 불꽃은 끝나면 스스로 지워진다.
func test_muzzle_flash_frees_itself() -> void:
	GameState.clear()
	var b: Node2D = load("res://scenes/battle.tscn").instantiate()
	add_child_autofree(b)
	await wait_process_frames(2)
	var before: int = b.view._fx.get_child_count()
	b.view._muzzle(Vector2(500, 500), Color.ORANGE)
	assert_eq(b.view._fx.get_child_count(), before + 1)
	await wait_seconds(float(DataDB.layout["anim"]["muzzle_sec"]) + 0.2)
	assert_eq(b.view._fx.get_child_count(), before, "번쩍이 끝나면 사라짐")
