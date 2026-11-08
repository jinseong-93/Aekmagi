extends GutTest
## QA: projectile_hits_same_lane_only — 투사체는 자기 줄의 잡귀만 맞힌다.


func test_projectile_hits_same_lane_only() -> void:
	var sim := SimFactory.make()
	assert_true(sim.place("haetae", 1, 0))
	var same := SimFactory.put_spirit(sim, "egg_ghost", 1, 4.0)
	var above := SimFactory.put_spirit(sim, "egg_ghost", 0, 2.0)
	var below := SimFactory.put_spirit(sim, "egg_ghost", 2, 2.0)
	SimFactory.run_seconds(sim, 2.0)
	assert_lt(same.hp, same.max_hp, "같은 줄 잡귀는 맞음")
	assert_eq(above.hp, above.max_hp, "위 줄은 안 맞음")
	assert_eq(below.hp, below.max_hp, "아래 줄은 안 맞음")


func test_no_shot_without_target_in_lane() -> void:
	var sim := SimFactory.make()
	assert_true(sim.place("haetae", 3, 0))
	SimFactory.put_spirit(sim, "egg_ghost", 4, 5.0)
	var fired := [0]
	sim.projectile_fired.connect(func(_p): fired[0] += 1)
	SimFactory.run_seconds(sim, 3.0)
	assert_eq(fired[0], 0, "자기 줄에 잡귀가 없으면 쏘지 않음")


func test_fast_projectile_does_not_tunnel() -> void:
	var sim := SimFactory.make()
	var g := BattleSim.Guardian.new()
	g.row = 2
	g.col = 0
	var s := SimFactory.put_spirit(sim, "egg_ghost", 2, 3.0)
	s.speed = 0.0
	sim.fire_projectile(g, 10.0, 500.0)  # 한 틱에 여러 칸을 건너뛰는 속도
	sim.tick()
	assert_eq(s.hp, s.max_hp - 10.0, "건너뛴 구간에 있던 잡귀도 맞음")


func test_projectile_marks_hit_for_impact_effect() -> void:
	var sim := SimFactory.make()
	var g := BattleSim.Guardian.new()
	g.row = 1
	g.col = 0
	var s := SimFactory.put_spirit(sim, "egg_ghost", 1, 2.0)
	s.speed = 0.0
	var removed := []
	sim.projectile_removed.connect(func(p): removed.append(p.hit))
	sim.fire_projectile(g, 1.0, 6.0)   # 같은 줄 잡귀를 맞힘
	g.row = 3
	sim.fire_projectile(g, 1.0, 6.0)   # 빈 줄: 끝까지 날아가 사라짐
	SimFactory.run_seconds(sim, 3.0)
	removed.sort()
	assert_eq(removed, [false, true], "맞힌 투사체만 hit(화면이 명중 불꽃을 그림)")
