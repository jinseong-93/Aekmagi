extends GutTest
## QA: unit_motion_returns_to_rest — 공격·피격·물기 몸짓은 끝나면 몸이 제자리(위치 0·크기 1·기울기 0)로 돌아온다.
## 빠르게 연달아 맞아도 어긋난 채로 남지 않는다(몸짓이 쌓여 캐릭터가 칸에서 벗어나는 일 방지).

var anim: Dictionary


func before_all() -> void:
	anim = DataLoader.load_all()["layout"]["anim"]


func _unit(spirit: bool) -> UnitView:
	var v := UnitView.new()
	add_child_autofree(v)
	v.setup("egg_ghost" if spirit else "haetae", "x", Color.GRAY, 125.0, spirit, anim)
	return v


func _assert_rest(v: UnitView, what: String) -> void:
	var b: Node2D = v._body
	assert_almost_eq(b.position.length(), 0.0, 0.5, what + ": 위치 제자리")
	assert_almost_eq(b.scale.x, 1.0, 0.01, what + ": 가로 크기 1")
	assert_almost_eq(b.scale.y, 1.0, 0.01, what + ": 세로 크기 1")
	assert_almost_eq(b.rotation, 0.0, 0.01, what + ": 기울기 0")


func test_hit_moves_then_returns() -> void:
	var v := _unit(true)
	v.hit()
	assert_gt(v._body.position.x, 0.0, "잡귀는 맞으면 오른쪽(뒤)으로 밀림")
	await wait_seconds(float(anim["hit_push_sec"]) + 0.15)
	_assert_rest(v, "피격 뒤")


func test_attack_lunges_forward_then_returns() -> void:
	var v := _unit(false)
	v.attack()
	await wait_seconds(float(anim["attack_in_sec"]) + 0.01)
	assert_gt(v._body.position.x, 0.0, "수호물은 쏠 때 오른쪽(앞)으로 내밂")
	await wait_seconds(float(anim["attack_out_sec"]) + 0.15)
	_assert_rest(v, "공격 뒤")


func test_rapid_hits_and_attacks_do_not_drift() -> void:
	var v := _unit(true)
	for i in 12:
		v.hit()
		v.bite()
		await wait_process_frames(2)
	await wait_seconds(maxf(float(anim["hit_push_sec"]), 0.25) + 0.2)
	_assert_rest(v, "연달아 맞은 뒤")


func test_bite_is_rate_limited() -> void:
	var v := _unit(true)
	v.bite()
	var first: float = v._last_bite
	v.bite()
	assert_eq(v._last_bite, first, "간격 안에선 다시 안 물음")
