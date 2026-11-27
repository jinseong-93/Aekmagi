class_name StageBot
extends RefCounted
## 플레이어 조작(place, collect_drop)만 쓰는 단순한 봇. 화면에 보이는 정보만 읽는다.
## 카드는 id가 아니라 데이터의 역할로 고른다(새 수호물이 생겨도 봇을 덜 고치게):
##   생산 = produce, 공격 = shoot, 감속 공격 = shoot + slow, 범위 한 방 = smash, 벽 = 능력 없음(체력으로 버팀)
## 전략: 부적은 반응 시간 뒤 줍기 → 잡귀가 보이는 줄에 공격수 → 압박받는 줄에 벽 →
##       생산을 col 0에 채움 → 공격수를 줄마다 3명까지 → 남는 부적으로 공격수 앞에 벽.
##       벽은 압박받는 줄에만 먼저 세운다(일찍 다 세우면 공격수 살 부적이 모자람).
## 전략 "wall"(장승 도배, 2026-11-08 사용자가 실제로 쓴 전략: "부적 짖고 쿨마다 라인에 몬스터오면 장승 새우고
##       부적 4~5개정도 짖고나서 공격 건물짖기 시작하고 장승 계속 짖고있으면 걍 너무. 쉽게 꺠지네"):
##       잡귀가 온 줄에 장승을 앞쪽에 세우고(대기마다) → 걸개 5개 → 공격수, 무너지는 장승은 계속 다시 세움.
##       난이도는 두 전략 중 더 잘하는 쪽으로 잰다(BotRunner.play_best) — 한 전략만 쉬우면 그게 사람에게도 쉬운 길.

const REACTION_MIN_SEC := 0.3   # 부적을 줍기까지 반응 시간: 판(시드)마다 이 사이에서 고정 — 사람마다 손 빠르기가 다르듯
const REACTION_MAX_SEC := 1.2   # (2026-11-08 하늘 부적이 없어지고 줄이 파일에 고정되자 시드끼리 판이 똑같아져서 봇 쪽에 차이를 둠)
const PRODUCER_COL := 0
const SHOOTER_COLS := [1, 2, 3]
const PRESSURE_SPIRITS := 2
const CLUMP_MIN := 4          # 도깨비를 쓸 만한 무더기 크기
const PRESSURE_DISTANCE := 3.0
const SPARE_TALISMAN_FOR_EXTRA_WALL := 200
const AMAKKI_X := 1.2   # 잡귀가 담장에서 이만큼(칸) 안으로 오면 액막이
const WALL_SPAM_COL := 5          # 장승 도배: 장승을 세울 앞쪽 칸
const WALL_SPAM_PRODUCERS := 5    # 장승 도배: 공격수보다 먼저 지을 걸개 수
const STALL_AMAKKI_SEC := 30.0   # 이만큼 버티기만 하면 그 줄에 액막이
const STALL_NEAR_CELLS := 3.0    # 담장에서 이만큼 안에서 버틸 때만(멀리서 버티는 건 공격수를 더 놓으면 됨)
const WALL_SPAM_RENEW_HP := 0.35  # 장승 도배: 체력이 이 비율 아래면 앞에 하나 더

var sim: BattleSim
var _stall_sec: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]   # 줄마다 버티기만 한 시간(게임 초)
var _stall_last_t := 0.0
var reaction_sec := 0.6
var producer := ""
var shooter := ""
var wall := ""
var slow_shooter := ""   # 공격 + 감속(청사초롱)
var smasher := ""        # 범위 한 방(도깨비)
var thorn_wall := ""     # 가시 벽(엄나무) — 세게 무는 잡귀 줄의 벽 (마당 2, 2026-11-09)
var stopper := ""        # 멈추게 하는 벽(체) — 뛰어넘는 잡귀 줄의 벽
var salter := ""         # 소금 단지 — 불에 덜 다치는 잡귀(불가사리) 줄의 공격수 앞
var revealer := ""       # 방상시 — 둔갑한 잡귀(구미호) 줄의 공격수 자리에 (마당 3, 2026-11-26)
var mirrorer := ""       # 드므 — 불 뿜는 잡귀(화마) 줄의 공격수 앞
var warder := ""         # 처용탈 — 병 옮기는 잡귀(역신) 줄의 공격수 앞
const HEAVY_BITER_DPS := 50.0   # 이만큼 세게 무는 잡귀가 있는 줄엔 가시 벽
var strategy := "balanced"   # "balanced" | "wall"


func _init(battle: BattleSim) -> void:
	sim = battle
	var rng := RandomNumberGenerator.new()
	rng.seed = battle.seed_used
	reaction_sec = rng.randf_range(REACTION_MIN_SEC, REACTION_MAX_SEC)
	for id in sim.stage["cards"]:
		var types: Array = []
		for a in sim.guardian_defs[id]["abilities"]:
			types.append(a["type"])
		if types.has("reveal") and revealer == "":
			revealer = id
		elif types.has("mirror") and mirrorer == "":
			mirrorer = id
		elif types.has("ward") and warder == "":
			warder = id
		elif types.has("smash") and smasher == "":
			smasher = id
		elif types.has("produce") and producer == "":
			producer = id
		elif types.has("shoot") and types.has("slow") and slow_shooter == "":
			slow_shooter = id
		elif types.has("shoot") and shooter == "":
			shooter = id
		elif types.has("thorns") and thorn_wall == "":
			thorn_wall = id
		elif types.has("count_stop") and stopper == "":
			stopper = id
		elif types.has("salt") and salter == "":
			salter = id
		elif types.is_empty() and wall == "":
			wall = id


## 이 줄에 세울 벽 카드: 세게 무는 잡귀가 있으면 가시 벽, 아니면 장승(없으면 있는 것).
func _wall_for(row: int) -> String:
	if thorn_wall != "":
		for s in sim.spirits:
			if s.row == row and s.dps >= HEAVY_BITER_DPS:
				return thorn_wall
	if wall != "":
		return wall
	return thorn_wall if thorn_wall != "" else stopper


func _has_wall_card() -> bool:
	return wall != "" or thorn_wall != "" or stopper != ""


func _is_blocker(def_id: String) -> bool:
	return def_id != "" and (def_id == wall or def_id == thorn_wall or def_id == stopper or def_id == salter)


func _walls_in(row: int) -> int:
	var n := 0
	for col in sim.cols:
		var g := sim.guardian_at(row, col)
		if g != null and (g.def_id == wall or g.def_id == thorn_wall or g.def_id == stopper):
			n += 1
	return n


## 불에 덜 다치는 잡귀(불가사리)가 오는 줄: 공격수 앞에 소금 단지.
func _try_salt() -> bool:
	if salter == "":
		return false
	for row in _rows_by_urgency():
		if _count(row, salter) > 0:
			continue
		for s in sim.spirits:
			if s.row == row and _resists_fire(s):
				# 벽이 있으면 그 바로 뒤(소금은 가까이만 닿음 — 벽을 무는 잡귀에게 닿게), 없으면 공격수 앞
				# (2026-11-10: 공격수 앞에만 놓으니 벽에서 두 칸 넘게 떨어져 소금이 안 닿았음)
				var w := _strongest_wall(row)
				var col := int(w.col) - 1 if w != null else _front_col(row) + 1
				while w != null and col >= 1 and sim.guardian_at(row, col) != null:
					col -= 1
				if col >= 1 and col < sim.cols and _nearest_spirit_x(row) > col + 1.0 and sim.place(salter, row, col):
					return true
				break
	return false


## 마당 3(2026-11-26): 이 판 잡귀를 푸는 수호물을 그 잡귀가 오는 줄에.
## 방상시: 둔갑한 잡귀 줄에 없으면 공격수 자리에. 드므·처용탈: 화마·역신 줄 공격수 바로 앞(벽보다 먼저).
func _try_palace() -> bool:
	for row in _rows_by_urgency():
		# 둔갑한 구미호는 벽을 지나 담장까지 옴(2026-11-26) → 공격수가 없어도 그 줄에 먼저 방상시(뒤쪽 칸부터)
		if revealer != "" and not _revealed_row(row) and _has_spirit_with(row, "disguise", true):
			if _place_first(revealer, row, SHOOTER_COLS) or _place_first(revealer, row, range(1, sim.cols)):
				return true
		for pair in [[mirrorer, "fire_breath"], [warder, "plague"]]:
			var card: String = pair[0]
			# 공격수가 먼저(이것만 깔다가 부적이 바닥나면 안 됨) — 공격수가 있는 줄에만
			if card == "" or _count(row, card) > 0 or _shooters(row) == 0 or not _has_spirit_with(row, pair[1], false):
				continue
			var col := _front_col(row) + 1
			while col < sim.cols and sim.guardian_at(row, col) != null:
				col += 1
			if col < sim.cols and _nearest_spirit_x(row) > col + 1.0 and sim.place(card, row, col):
				return true
	return false


## 이 줄을 꿰뚫어 보는 방상시가 있는지(자기 줄·위아래 row_span줄, 2026-11-27).
func _revealed_row(row: int) -> bool:
	if revealer == "":
		return false
	var span := 0
	for a in sim.guardian_defs[revealer]["abilities"]:
		if a["type"] == "reveal":
			span = int(a.get("row_span", 0))
	for r in range(maxi(row - span, 0), mini(row + span, sim.rows - 1) + 1):
		if _count(r, revealer) > 0:
			return true
	return false


func _has_spirit_with(row: int, type_name: String, hidden_only: bool) -> bool:
	for s in sim.spirits:
		if s.row != row or (hidden_only and not s.hidden):
			continue
		for a in sim.spirit_defs[s.def_id].get("abilities", []):
			if a["type"] == type_name:
				return true
	return false


func _resists_fire(s) -> bool:
	for a in sim.spirit_defs[s.def_id].get("abilities", []):
		if a["type"] == "fire_resist":
			return true
	return false


func step() -> void:
	for d in sim.drops.duplicate():
		if sim.time_sec >= d.land_time + reaction_sec:
			sim.collect_drop(d.uid)
	# 액막이: 잡귀가 담장에 거의 닿은 줄에 쓴다(사람처럼 마지막 순간에)
	# + 버티기만 하는 줄: 잡귀가 다 나온 뒤에도 잡귀가 오래 물고 있는데 그 줄에 쏠 공격수가 없으면 쓸어 냄(사람이 끝에 하듯)
	#   (2026-11-20 7판 시드 44: 물귀신이 2번째 칸에서 장승만 물고, 봇은 장승을 다시 세우기만 해서 900초 동안 안 끝났음)
	_track_stalls()
	if sim.amakki_left > 0:
		for row in sim.rows:
			if _nearest_spirit_x(row) < AMAKKI_X or (sim.is_all_spawned() and _stall_sec[row] >= STALL_AMAKKI_SEC):
				sim.use_amakki(row)
				break
	if strategy == "wall" and _has_wall_card():
		_try_build_wall_spam()
	else:
		_try_build()


## 장승 도배(사용자 전략). 순서: 잡귀 온 줄에 장승 → 걸개 5개 → 공격수 → 약해진 장승 앞에 또 장승.
func _try_build_wall_spam() -> void:
	if smasher != "" and _try_smash():
		return
	if _try_salt():
		return
	if _try_palace():
		return
	# 0.5) 뛰어넘는 잡귀가 오는 줄: 체(있으면)로 먼저
	if stopper != "":
		for row in _rows_by_urgency():
			if _leapers_in(row) > 0 and not _has_leap_wall_in_front(row):
				var c := mini(WALL_SPAM_COL, int(_nearest_spirit_x(row)) - 2)
				if c >= 1 and sim.place(stopper, row, c):
					return
	# 1) 잡귀가 있는데 버티는 장승이 없는 줄(담장에 가까운 줄부터)
	for row in _rows_by_urgency():
		if _spirits_in(row) == 0:
			continue
		var w := _strongest_wall(row)
		if w == null or w.hp < w.max_hp * WALL_SPAM_RENEW_HP:
			var col := WALL_SPAM_COL if w == null else int(w.col) - 1
			# 잡귀가 이미 그 칸 가까이 왔으면 한 칸씩 뒤로
			while col >= 1 and (sim.guardian_at(row, col) != null or _nearest_spirit_x(row) <= col + 1.0):
				col -= 1
			if col >= 1 and sim.place(_wall_for(row), row, col):
				return
	# 2) 걸개 5개까지
	if producer != "":
		var n := 0
		for row in sim.rows:
			n += _count(row, producer)
		if n < WALL_SPAM_PRODUCERS:
			for row in [2, 1, 3, 0, 4]:
				if sim.guardian_at(row, PRODUCER_COL) == null and _nearest_spirit_x(row) > PRODUCER_COL + 2.0:
					if sim.place(producer, row, PRODUCER_COL):
						return
					break
			return   # 걸개를 먼저 — 부적을 모음
	# 3) 공격수: 잡귀가 많은 줄부터, 줄마다 3명까지
	var best_row := -1
	for row in sim.rows:
		if _shooters(row) < SHOOTER_COLS.size() and (_has_free_shooter_col(row) or not _is_rich()):
			if best_row < 0 or _spirits_in(row) > _spirits_in(best_row) or \
					(_spirits_in(row) == _spirits_in(best_row) and _shooters(row) < _shooters(best_row)):
				best_row = row
	if best_row >= 0:
		var card := shooter
		if slow_shooter != "" and _shooters(best_row) >= 1 and _count(best_row, slow_shooter) == 0:
			card = slow_shooter
		_place_first(card, best_row, SHOOTER_COLS)


## 이 줄에서 체력이 가장 많이 남은 장승(없으면 null).
func _strongest_wall(row: int) -> BattleSim.Guardian:
	var best: BattleSim.Guardian = null
	for col in sim.cols:
		var g := sim.guardian_at(row, col)
		if g != null and (g.def_id == wall or g.def_id == thorn_wall or g.def_id == stopper) and (best == null or g.hp > best.hp):
			best = g
	return best


func _try_build() -> void:
	# 0) 무더기: 3×3에 잡귀가 CLUMP_MIN 이상 모인 곳에 도깨비
	if smasher != "" and _try_smash():
		return
	if _try_salt():
		return
	if _try_palace():
		return
	# 0.5) 뛰어넘는 잡귀(혼불·야광귀)가 오는 줄: 공격수 앞에 뛰어넘기를 막는 벽이 없으면 먼저 세움(체가 있으면 체 — 싸고 멈추게 함)
	var leap_wall := stopper if stopper != "" else (wall if wall != "" and sim.guardian_defs[wall].get("blocks_leap", false) else "")
	if leap_wall != "":
		for row in _rows_by_urgency():
			if _leapers_in(row) > 0 and not _has_leap_wall_in_front(row):
				var col := _front_col(row) + 1
				if col < sim.cols and _nearest_spirit_x(row) > col + 1.0 and sim.place(leap_wall, row, col):
					return
	# 1) 잡귀가 있는데 공격수가 없는 줄 — 담장에 가장 가까이 온 잡귀가 있는 줄부터(가장 급한 곳)
	var urgent := -1
	for row in sim.rows:
		if _spirits_in(row) > 0 and _shooters(row) == 0:
			if urgent < 0 or _nearest_spirit_x(row) < _nearest_spirit_x(urgent):
				urgent = row
	if urgent >= 0:
		# 공격수 자리(1~3열)가 벽·잡귀로 막혔으면 생산 칸(0열)이라도 — 벽 뒤에 공격수가 없으면 영원히 벽만 다시 세우는 판이 됨
		# (2026-11-08 stage_09 시드 -1: 혼불이 장승만 물고 900초 동안 안 끝남)
		if not _place_first(shooter, urgent, SHOOTER_COLS) and _nearest_spirit_x(urgent) > PRODUCER_COL + 1.0:
			_place_first(shooter, urgent, [PRODUCER_COL])
		return
	# 2) 압박받는 줄(잡귀 2마리 이상, 또는 공격수 3칸 안까지 옴)에만 벽 — 공격수 바로 앞 칸
	if _has_wall_card():
		for row in sim.rows:
			if _walls_in(row) == 0 and _under_pressure(row):
				var col := _front_col(row) + 1
				if col < sim.cols and _nearest_spirit_x(row) > col + 1.0 and sim.place(_wall_for(row), row, col):
					return
	# 3) 생산
	if producer != "":
		for row in [2, 1, 3, 0, 4]:
			# 잡귀가 이미 공격수 뒤까지 들어온 줄엔 다시 놓지 않는다(먹히기만 하고 끝없이 반복됨)
			if sim.guardian_at(row, PRODUCER_COL) == null and _nearest_spirit_x(row) > PRODUCER_COL + 2.0:
				if sim.place(producer, row, PRODUCER_COL):
					return
				break
	# 4) 공격수를 줄마다 고르게
	var best_row := -1
	for row in sim.rows:
		if _shooters(row) < SHOOTER_COLS.size() and (_has_free_shooter_col(row) or not _is_rich()):
			if best_row < 0 or _shooters(row) < _shooters(best_row) or \
					(_shooters(row) == _shooters(best_row) and _spirits_in(row) > _spirits_in(best_row)):
				best_row = row
	if best_row >= 0:
		# 줄마다 감속 공격수 하나(있으면): 공격수가 이미 하나 있는 줄의 둘째 자리에
		var card := shooter
		if slow_shooter != "" and _shooters(best_row) >= 1 and _count(best_row, slow_shooter) == 0:
			card = slow_shooter
		if _place_first(card, best_row, SHOOTER_COLS):
			return
	# 5) 남는 부적으로 벽(공격수 앞)
	if _has_wall_card() and sim.talisman >= SPARE_TALISMAN_FOR_EXTRA_WALL:
		for row in sim.rows:
			var col := _front_col(row) + 1
			if _walls_in(row) == 0 and col < sim.cols and _nearest_spirit_x(row) > col + 1.0 and sim.place(_wall_for(row), row, col):
				return


func _under_pressure(row: int) -> bool:
	return _spirits_in(row) >= PRESSURE_SPIRITS or _nearest_spirit_x(row) - (_front_col(row) + 0.5) < PRESSURE_DISTANCE


## 이 줄에서 가장 오른쪽 수호물(벽 제외)의 칸. 없으면 0.
func _front_col(row: int) -> int:
	var front := 0
	for col in sim.cols:
		var g := sim.guardian_at(row, col)
		if g != null and not _is_blocker(g.def_id):
			front = col
	return front


## 빈 칸 중 3×3 범위에 잡귀가 가장 많이 들어오는 곳을 찾아 도깨비를 놓는다.
func _try_smash() -> bool:
	var best := Vector2i(-1, -1)
	var best_n := CLUMP_MIN - 1
	for row in sim.rows:
		for col in range(1, sim.cols):
			if sim.guardian_at(row, col) != null:
				continue
			var n := 0
			for sp in sim.spirits:
				# 준비 시간 동안 조금 걸어오므로 왼쪽으로 반 칸 여유
				if absi(sp.row - row) <= 1 and sp.x >= col - 1 and sp.x <= col + 2.5:
					n += 1
			if n > best_n:
				best_n = n
				best = Vector2i(row, col)
	return best.x >= 0 and sim.place(smasher, best.x, best.y)


## 이 줄의 공격수 자리(1~3열)에 빈 칸이 있나. 소금 단지·벽이 그 자리를 다 차지한 줄을 고르면
## 부적이 쌓여도 아무것도 못 놓고 멈춘다(2026-11-10 17판: 부적 525를 들고 불가사리 한 마리를 100초 넘게 구경).
## 부적이 넉넉할 때만 "자리가 찬 줄은 건너뛰고 다른 줄에" 놓는다. 빠듯할 땐 예전처럼 급한 줄만 보고 기다림
## (늘 건너뛰게 했더니 5판에서 벽 살 부적까지 공격수에 써서 짐).
func _is_rich() -> bool:
	return sim.talisman >= SPARE_TALISMAN_FOR_EXTRA_WALL


func _has_free_shooter_col(row: int) -> bool:
	for col in SHOOTER_COLS:
		if sim.guardian_at(row, col) == null:
			return true
	return false


## 줄마다 "잡귀가 물고 있는데 그 잡귀를 쏠 공격수(잡귀보다 왼쪽)가 없는" 시간을 잰다.
func _track_stalls() -> void:
	var dt := sim.time_sec - _stall_last_t
	_stall_last_t = sim.time_sec
	for row in sim.rows:
		var stuck := false
		for s in sim.spirits:
			if s.row == row and s.attacking and s.x < STALL_NEAR_CELLS:
				stuck = true
				for col in sim.cols:
					var g := sim.guardian_at(row, col)
					if g != null and col < s.x and _count_shooter_def(g.def_id):
						stuck = false
		_stall_sec[row] = _stall_sec[row] + dt if stuck else 0.0


func _count_shooter_def(def_id: String) -> bool:
	return def_id == shooter or (slow_shooter != "" and def_id == slow_shooter)


func _place_first(card: String, row: int, cols: Array) -> bool:
	if card == "":
		return false
	for col in cols:
		if sim.guardian_at(row, col) == null:
			return sim.place(card, row, col)
	return false


func _count(row: int, card: String) -> int:
	var n := 0
	for col in sim.cols:
		var g := sim.guardian_at(row, col)
		if g != null and g.def_id == card:
			n += 1
	return n


func _leapers_in(row: int) -> int:
	var n := 0
	for sp in sim.spirits:
		if sp.row == row:
			for a in sim.spirit_defs[sp.def_id].get("abilities", []):
				if a["type"] == "leap":
					n += 1
	return n


## 공격수들 앞(오른쪽)에 뛰어넘기를 막는 수호물이 있나.
func _has_leap_wall_in_front(row: int) -> bool:
	for col in range(_front_col(row) + 1, sim.cols):
		var g := sim.guardian_at(row, col)
		if g != null and sim.guardian_defs[g.def_id].get("blocks_leap", false):
			return true
	return false


## 담장에 가까운 잡귀가 있는 줄부터.
func _rows_by_urgency() -> Array:
	var rows: Array = range(sim.rows)
	rows.sort_custom(func(a, b): return _nearest_spirit_x(a) < _nearest_spirit_x(b))
	return rows


func _shooters(row: int) -> int:
	return _count(row, shooter) + (_count(row, slow_shooter) if slow_shooter != "" else 0)


func _spirits_in(row: int) -> int:
	var n := 0
	for s in sim.spirits:
		if s.row == row:
			n += 1
	return n


## 이 줄에서 가장 왼쪽(담장에 가까운) 잡귀의 x. 없으면 아주 큰 값.
func _nearest_spirit_x(row: int) -> float:
	var best := INF
	for s in sim.spirits:
		if s.row == row:
			best = minf(best, s.x)
	return best if best < INF else 1e9


## 한 판을 끝까지 돌리고 기록용 결과를 돌려준다.
static func play(battle: BattleSim, max_sec: float = 900.0, strategy: String = "balanced") -> Dictionary:
	var bot := StageBot.new(battle)
	bot.strategy = strategy
	var used := [0]
	battle.amakki_used.connect(func(_r): used[0] += 1)
	while battle.result == BattleSim.Result.PLAYING and battle.time_sec < max_sec:
		bot.step()
		battle.tick()
	return {
		"stage": battle.stage["id"],
		"cleared": battle.result == BattleSim.Result.WON,
		"game_sec": snappedf(battle.time_sec, 0.1),
		"amakki_used": used[0],
		"talisman_left": battle.talisman,
		"strategy": strategy,
	}


## 두 결과 중 더 잘한 쪽: 이김 > 액막이 적게 > 부적 많이.
static func better(a: Dictionary, b: Dictionary) -> Dictionary:
	if a["cleared"] != b["cleared"]:
		return a if a["cleared"] else b
	if a["amakki_used"] != b["amakki_used"]:
		return a if a["amakki_used"] < b["amakki_used"] else b
	return a if a["talisman_left"] >= b["talisman_left"] else b
