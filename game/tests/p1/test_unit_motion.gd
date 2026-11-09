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


## 2026-11-09 손맛: 큰 피해일수록 크게 밀리고, 맞은 자세로 잠깐 멈췄다(히트스톱) 제자리로. 마지막 한 방은 번쩍·커졌다 사라짐.
func test_hit_strength_scales_and_still_returns() -> void:
	var small := _unit(true)
	var big := _unit(true)
	small.hit(BattleView.hit_strength(5.0, anim))
	big.hit(BattleView.hit_strength(1800.0, anim))
	assert_gt(big._body.position.x, small._body.position.x * 1.5, "큰 한 방이 훨씬 크게 밀림")
	await wait_seconds(float(anim["hit_hold_sec"]) * 0.5)
	assert_gt(big._body.position.x, 0.0, "맞은 자세로 잠깐 멈춤")
	await wait_seconds(float(anim["hit_hold_sec"]) * float(anim["hit_strength_max"]) + float(anim["hit_push_sec"]) + 0.2)
	_assert_rest(small, "약한 피격 뒤")
	_assert_rest(big, "센 피격 뒤")


func test_hit_strength_range() -> void:
	assert_eq(BattleView.hit_strength(0.0, anim), float(anim["hit_strength_min"]), "체력이 늘어난 경우(피해 0)는 최소")
	assert_eq(BattleView.hit_strength(99999.0, anim), float(anim["hit_strength_max"]), "상한")
	assert_almost_eq(BattleView.hit_strength(float(anim["hit_ref_damage"]), anim), 1.0, 0.001, "기준 피해 = 1")


func test_kill_pops_then_dissolves() -> void:
	var v := _unit(true)
	v.dissolve()
	assert_gt(v._body.scale.x, 1.0, "마지막 한 방: 살짝 커짐")
	assert_true(v._dying)


## 기본 공격(해태 한 방)은 세기 1 이상 — 손맛을 넣다가 평소 피격이 오히려 약해졌던 실수(2026-11-09) 막기
func test_basic_hit_not_weaker_than_before() -> void:
	var dmg := float(DataDB.guardians["haetae"]["abilities"][0]["damage"])
	assert_gte(BattleView.hit_strength(dmg, anim), 1.0)
