class_name HumanBot
extends StageBot
## 사람 흉내 봇(2026-11-27 사용자: "응 사람 흉내 봇부터 진행해줘"). StageBot의 판단은 그대로 쓰되 사람처럼 제약을 건다:
## - 생각하는 시간: 한 번 놓은 뒤 think_sec(실력별 범위) 동안은 다음 수호물을 놓지 않는다(손이 하나).
## - 부적: 떨어진 뒤 drop_react_sec 뒤에 줍고, drop_miss 확률로 아예 놓친다(사라짐).
## - 액막이: 잡귀가 담장에서 amakki_x칸 안에 올 때 — 처음 하는 사람은 늦게 누른다.
## - 모르는 카드: unknown_cards에 든 카드는 쓰지 않는다(처음 본 수호물의 쓰임을 아직 모름 — 진 뒤에 배움).
## 판정에 쓰는 것은 플레이어 조작(place, collect_drop, use_amakki)뿐 — 게임 결과를 바꾸는 특권은 없다.
## 봇 자신의 흔들림은 따로 시드 고정한 RNG(게임 RNG와 별개)라 같은 입력이면 같은 판이 나온다.

const ROLES := ["producer", "shooter", "wall", "slow_shooter", "smasher", "thorn_wall", "stopper", "salter", "revealer", "mirrorer", "warder"]

var profile: Dictionary
var rng := RandomNumberGenerator.new()
var _next_action := 0.0
var _acted := false
var _drop_at := {}   # 부적 uid → 주울 판 시각(INF = 놓침)


func _init(battle: BattleSim, prof: Dictionary, bot_seed: int, unknown_cards: Array = []) -> void:
	super(battle)
	profile = prof
	rng.seed = bot_seed
	strategy = "wall" if bool(prof.get("uses_wall_strategy_from_start", false)) else "balanced"
	for role in ROLES:
		if unknown_cards.has(get(role)):
			set(role, "")
	battle.guardian_placed.connect(func(_g): _acted = true)


func _range(key: String) -> float:
	var r: Array = profile[key]
	return rng.randf_range(float(r[0]), float(r[1]))


func step() -> void:
	# 부적: 떨어진 것마다 한 번 정함(언제 주울지 / 놓칠지)
	for d in sim.drops.duplicate():
		if not _drop_at.has(d.uid):
			_drop_at[d.uid] = INF if rng.randf() < float(profile["drop_miss"]) else d.land_time + _range("drop_react_sec")
		if sim.time_sec >= float(_drop_at[d.uid]):
			sim.collect_drop(d.uid)
	# 액막이: 실력별 거리(처음 하는 사람은 늦게)
	_track_stalls()
	if sim.amakki_left > 0:
		for row in sim.rows:
			if _nearest_spirit_x(row) < float(profile["amakki_x"]) or (sim.is_all_spawned() and _stall_sec[row] >= STALL_AMAKKI_SEC):
				sim.use_amakki(row)
				break
	# 놓기: 생각하는 시간이 지난 뒤에만
	if sim.time_sec < _next_action:
		return
	_acted = false
	if strategy == "wall" and _has_wall_card():
		_try_build_wall_spam()
	else:
		_try_build()
	if _acted:
		_next_action = sim.time_sec + _range("think_sec")
