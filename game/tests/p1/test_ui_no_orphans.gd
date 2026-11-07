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
