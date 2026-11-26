class_name BattleSim
extends RefCounted
## 한 판의 시뮬레이션. 화면·노드를 참조하지 않는다.
## - 고정 틱(balance.tick_hz)으로만 진행: 바깥에서 tick()을 부른다.
## - 난수는 시드 고정 RNG 하나만 쓴다 → 같은 시드 + 같은 조작 = 같은 판.
## - 플레이어 조작은 place() / collect_drop() / remove_guardian() 뿐(봇도 이것만 쓴다).
## - 위치 단위는 "칸". x=0이 담장 쪽 그리드 왼쪽 끝, x=cols가 오른쪽 끝(대문 쪽).
## view는 아래 시그널을 받아 그리고, 위치는 객체의 값을 읽기만 한다.

signal talisman_changed(amount: int)
signal card_used(card_id: String, cooldown_sec: float)
signal guardian_placed(g: Guardian)
signal guardian_hit(g: Guardian)
signal guardian_died(g: Guardian)
signal guardian_removed(g: Guardian)   # 플레이어가 거둠(환불 없음)
signal guardian_spent(g: Guardian)     # 능력을 다 쓰고 떠남(한 번 치는 도깨비)
signal smash_windup_started(g: Guardian, windup_sec: float)
signal smashed(row: int, col: int, radius: int)
signal spirit_spawned(s: Spirit)
signal spirit_hit(s: Spirit)
signal spirit_died(s: Spirit)
signal puddle_changed(row: int, col: int, active: bool)
signal spirit_split(s: Spirit)   # 분열하며 사라짐(퇴치 아님)
signal projectile_fired(p: Projectile)
signal projectile_removed(p: Projectile)
signal drop_spawned(d: Drop)
signal drop_removed(d: Drop, collected: bool)
signal big_wave_warning(label: String)
signal amakki_used(row: int)   # 플레이어가 액막이를 쓴 줄
# 마당 2(2026-11-09) 능력 — 화면 연출용
signal thorns_pricked(g: Guardian, s: Spirit)            # 엄나무 가시에 찔림
signal spirit_stunned(s: Spirit, sec: float)              # 체 구멍 세는 중
signal salt_thrown(g: Guardian, range_cells: float)       # 소금 뿌림
signal talisman_stolen(s: Spirit, amount: int, col: int)  # 야광귀가 부적을 훔침
signal spirit_hopped(s: Spirit, from_row: int)            # 이무기가 옆 줄로
# 마당 3(2026-11-26) 능력 — 화면 연출용
signal spirit_revealed(s: Spirit)                          # 구미호 둔갑이 풀림
signal fire_breathed(s: Spirit, g: Guardian)               # 화마가 멀리서 불을 뿜음(틱마다 — 화면이 간격을 둠)
signal mirror_scared(s: Spirit, g: Guardian, sec: float)   # 드므 물에 비친 제 얼굴에 놀람
signal guardian_sick_changed(g: Guardian, sick: bool)      # 역신의 병에 걸림/나음
signal ward_repelled(g: Guardian, s: Spirit)               # 처용탈 앞에서 역신이 물러남
signal heads_shed(s: Spirit, heads_left: int)              # 대적 머리가 떨어짐
signal battle_ended(won: bool, breached_row: int)

enum Result { PLAYING, WON, LOST }
enum DropKind { PRODUCED }   # 부적은 부적 걸개가 만든 것뿐(2026-11-08 하늘 부적 없앰)
enum PlaceError { OK, UNKNOWN_CARD, OUT_OF_GRID, OCCUPIED, SPIRIT_IN_CELL, NOT_ENOUGH_TALISMAN, COOLDOWN, BATTLE_OVER }


class Guardian:
	var uid: int
	var def_id: String
	var row: int
	var col: int
	var hp: float
	var max_hp: float
	var abilities: Array[Ability] = []
	var alive := true
	var sick_left := 0.0      # 역신의 병 남은 초(0 = 안 아픔). 아프면 공격이 느려짐(마당 3)
	var sick_factor := 1.0    # 아픈 동안 공격 속도 배수

	func center_x() -> float:
		return col + 0.5


class Spirit:
	var uid: int
	var def_id: String
	var row: int
	var x: float
	var prev_x: float
	var hp: float
	var max_hp: float
	var speed: float
	var dps: float
	var attacking := false
	var alive := true
	var base_max_hp := 0.0   # 커지기(grow) 전 값
	var base_dps := 0.0
	var size_factor := 1.0   # 커진 비율(화면 크기에도 씀)
	var slow_factor := 1.0   # 1 = 정상, 0.5 = 절반 속도
	var slow_left := 0.0     # 감속 남은 초
	var stun_left := 0.0     # 꼼짝 못 하는 남은 초(체 구멍 세기)
	var hidden := false      # 둔갑 중(구미호): 수호물이 못 알아봐서 쏘지 않고 투사체도 지나감(마당 3)
	var abilities: Array[Ability] = []


class Projectile:
	var uid: int
	var row: int
	var x: float
	var prev_x: float
	var speed: float
	var damage: float
	var alive := true
	var source_id := ""         # 쏜 수호물 id (화면에서 색 고르기용)
	var hit := false            # 잡귀를 맞혀서 사라졌나(화면: 명중 불꽃)
	var effects: Dictionary = {} # 맞으면 걸 효과(예: slow_factor, slow_sec)
	var element := ""            # 속성("fire" 등) — 불가사리는 불에 덜 다침


class Drop:
	var uid: int
	var kind: DropKind
	var amount: int
	var row: int
	var x: float
	var spawn_time: float
	var land_time: float
	var expire_time: float
	var alive := true


# --- 데이터 ---
var balance: Dictionary
var guardian_defs: Dictionary
var spirit_defs: Dictionary
var stage: Dictionary
var rows: int
var cols: int
var dt: float

# --- 상태 (view는 읽기만) ---
var tick_count := 0
var time_sec := 0.0
var talisman := 0
var result := Result.PLAYING
var breached_row := -1
var breached_by := ""                 # 담장을 넘은 잡귀의 id(패배 힌트용, 안 졌으면 "")
var placed_by_row: Dictionary = {}    # 줄 → {카드 id: 이 판에 그 줄에 놓은 수} (패배 힌트용 — 먹힌 것도 셈)
var grid: Array = []                  # grid[row][col] → Guardian 또는 null
var spirits: Array[Spirit] = []
var projectiles: Array[Projectile] = []
var drops: Array[Drop] = []
var card_cooldowns: Dictionary = {}   # card_id → 남은 초
var seed_used := 0   # 이 판의 시드(봇이 "다른 사람처럼" 굴 때 씀)
var amakki_left := 0                  # 이 판에 남은 액막이(플레이어가 줄을 골라 씀)
var closest_spirit_x := INF           # 이 판에서 잡귀가 담장에 가장 가까이 온 거리(칸) — 별 판정용
var puddles: Dictionary = {}          # Vector2i(row, col) → {expire, factor}
var spirits_defeated := 0             # 퇴치한 잡귀 수(분열은 퇴치 아님)
var extra_spawned := 0                # 웨이브 밖에서 생긴 잡귀(분열 등)

var _rng := RandomNumberGenerator.new()
var _next_uid := 1
var _spawn_index := 0
var _spawns: Array = []
var _big_wave_index := 0
var _big_waves: Array = []


## defs: DataLoader.load_all() 결과. seed_value를 생략하면 스테이지 시드를 쓴다.
func _init(defs: Dictionary, stage_def: Dictionary, seed_value: int = -1) -> void:
	balance = defs["balance"]
	guardian_defs = defs["guardians"]
	spirit_defs = defs["spirits"]
	stage = stage_def
	rows = int(balance["grid"]["rows"])
	cols = int(balance["grid"]["cols"])
	dt = 1.0 / float(balance["tick_hz"])
	_rng.seed = seed_value if seed_value >= 0 else int(stage["seed"])
	seed_used = _rng.seed

	talisman = int(balance["economy"]["start_talisman"])
	for r in rows:
		var line := []
		line.resize(cols)
		grid.append(line)
	for card_id in stage["cards"]:
		card_cooldowns[card_id] = 0.0
	amakki_left = int(balance["amakki"]["charges"])

	_spawns = stage["spawns"].duplicate()
	_spawns.sort_custom(func(a, b): return a["time"] < b["time"])
	_big_waves = stage["big_waves"].duplicate()
	_big_waves.sort_custom(func(a, b): return a["time"] < b["time"])


# =========================================================
# 플레이어 조작
# =========================================================

func can_place(card_id: String, row: int, col: int) -> PlaceError:
	if result != Result.PLAYING:
		return PlaceError.BATTLE_OVER
	if not card_cooldowns.has(card_id) or not guardian_defs.has(card_id):
		return PlaceError.UNKNOWN_CARD
	if row < 0 or row >= rows or col < 0 or col >= cols:
		return PlaceError.OUT_OF_GRID
	if grid[row][col] != null:
		return PlaceError.OCCUPIED
	# 잡귀 몸이 들어와 있는 칸엔 못 놓는다. 놓으면 공격수는 자기 칸 안쪽 잡귀를 못 맞히고
	# 잡귀는 그걸 먹기만 해서, 다시 놓기를 반복하면 판이 끝나지 않는다(2026-11-07 9스테이지에서 발견).
	# 예외: 데이터에 can_place_on_spirit인 수호물(한 번 치고 떠나는 도깨비 — 무더기 위에 떨어뜨리는 게 핵심)
	if _spirit_in_cell(row, col) and not guardian_defs[card_id].get("can_place_on_spirit", false):
		return PlaceError.SPIRIT_IN_CELL
	if card_cooldowns[card_id] > 0.0:
		return PlaceError.COOLDOWN
	if talisman < int(guardian_defs[card_id]["cost"]):
		return PlaceError.NOT_ENOUGH_TALISMAN
	return PlaceError.OK


func _spirit_in_cell(row: int, col: int) -> bool:
	for s in spirits:
		if s.alive and s.row == row and s.x >= col and s.x < col + 1:
			return true
	return false


func place(card_id: String, row: int, col: int) -> bool:
	if can_place(card_id, row, col) != PlaceError.OK:
		return false
	var def: Dictionary = guardian_defs[card_id]
	_add_talisman(-int(def["cost"]))
	var g := Guardian.new()
	g.uid = _new_uid()
	g.def_id = card_id
	g.row = row
	g.col = col
	g.max_hp = float(def["hp"])
	g.hp = g.max_hp
	for ability_def in def["abilities"]:
		var ability := AbilityFactory.create(ability_def)
		if ability != null:
			g.abilities.append(ability)
	grid[row][col] = g
	var in_row: Dictionary = placed_by_row.get(row, {})
	in_row[card_id] = int(in_row.get(card_id, 0)) + 1
	placed_by_row[row] = in_row
	card_cooldowns[card_id] = float(def["cooldown_sec"])
	card_used.emit(card_id, card_cooldowns[card_id])
	guardian_placed.emit(g)
	return true


## 거두기: 칸의 수호물을 없앤다. 환불 없음(DESIGN). 칸이 비어 다시 놓을 수 있다.
func remove_guardian(row: int, col: int) -> bool:
	if result != Result.PLAYING:
		return false
	var g := guardian_at(row, col)
	if g == null:
		return false
	g.alive = false
	grid[row][col] = null
	guardian_removed.emit(g)
	return true


func collect_drop(drop_uid: int) -> bool:
	if result != Result.PLAYING:
		return false
	for d in drops:
		if d.uid == drop_uid and d.alive:
			d.alive = false
			drops.erase(d)
			_add_talisman(d.amount)
			drop_removed.emit(d, true)
			return true
	return false


# =========================================================
# 진행
# =========================================================

func tick() -> void:
	if result != Result.PLAYING:
		return
	tick_count += 1
	time_sec = tick_count * dt

	_tick_waves()
	_tick_economy()
	_tick_puddles()
	_tick_cooldowns()
	_tick_guardians()
	_tick_projectiles()
	_tick_spirits()
	if result == Result.PLAYING and is_all_spawned() and spirits.is_empty():
		_end(true, -1)


func amakki_used_count() -> int:
	return int(balance["amakki"]["charges"]) - amakki_left


func is_all_spawned() -> bool:
	return _spawn_index >= _spawns.size()


func spawns_total() -> int:
	return _spawns.size()


## 지금까지 알려진 전체 잡귀 수(웨이브 + 분열로 생긴 것).
func spirits_total_known() -> int:
	return _spawns.size() + extra_spawned


func spawns_done() -> int:
	return _spawn_index


func guardian_at(row: int, col: int) -> Guardian:
	if row < 0 or row >= rows or col < 0 or col >= cols:
		return null
	return grid[row][col]


# =========================================================
# 능력 조각이 부르는 함수
# =========================================================

## from_x 오른쪽, range_cells 안, 화면에 들어온 잡귀가 같은 줄에 있는가.
func has_target_ahead(row: int, from_x: float, range_cells: float) -> bool:
	var max_x: float = minf(from_x + range_cells, balance["lane"]["targetable_max_x_cells"])
	for s in spirits:
		if s.row == row and s.alive and not s.hidden and s.x > from_x and s.x <= max_x:
			return true
	return false


func fire_projectile(from: Guardian, damage: float, speed: float, element: String = "") -> void:
	var p := Projectile.new()
	p.uid = _new_uid()
	p.row = from.row
	p.x = from.center_x()
	p.prev_x = p.x
	p.speed = speed
	p.damage = damage
	p.source_id = from.def_id
	p.element = element
	for ability in from.abilities:
		p.effects.merge(ability.projectile_effect(), true)
	projectiles.append(p)
	projectile_fired.emit(p)


## 물웅덩이: 이미 있으면 시간만 다시 채운다.
func add_puddle(row: int, col: int, duration_sec: float, factor: float) -> void:
	var key := Vector2i(row, col)
	var is_new := not puddles.has(key)
	puddles[key] = {"expire": time_sec + duration_sec, "factor": factor}
	if is_new:
		puddle_changed.emit(row, col, true)


## 수호물 공격 속도 배수(웅덩이 칸·역신의 병이면 느려짐, 둘 다면 곱함). 1 = 정상.
func attack_speed_factor(unit) -> float:
	var f := 1.0
	if unit is Guardian:
		var p: Variant = puddles.get(Vector2i(unit.row, unit.col))
		if p != null:
			f *= p["factor"]
		if unit.sick_left > 0.0:
			f *= unit.sick_factor
	return f


## (row, col) 중심 범위 안(가로 col-radius ~ col+1+radius, 세로 row±radius)에 잡귀가 있나.
func has_spirit_in_area(row: int, col: int, radius: int) -> bool:
	for s in spirits:
		if s.alive and _in_area(s, row, col, radius):
			return true
	return false


func _in_area(s: Spirit, row: int, col: int, radius: int) -> bool:
	return absi(s.row - row) <= radius and s.x >= col - radius and s.x <= col + 1 + radius


func smash_windup(g: Guardian, windup_sec: float) -> void:
	smash_windup_started.emit(g, windup_sec)


## 범위 피해(도깨비 방망이).
func smash_area(g: Guardian, radius: int, damage: float) -> void:
	smashed.emit(g.row, g.col, radius)
	for s in spirits.duplicate():
		if s.alive and _in_area(s, g.row, g.col, radius):
			_damage_spirit(s, damage)


## 능력을 다 쓴 수호물이 떠난다(칸이 빔).
func spend_guardian(g: Guardian) -> void:
	if not g.alive:
		return
	g.alive = false
	grid[g.row][g.col] = null
	guardian_spent.emit(g)


## 엄나무 가시: 무는 잡귀에게 피해(불 아님).
func thorn_hit(g: Guardian, s: Spirit, damage: float) -> void:
	if not s.alive:
		return
	thorns_pricked.emit(g, s)
	_damage_spirit(s, damage)


## 체: 잡귀를 sec 동안 꼼짝 못 하게(걷기·물기 멈춤). 더 긴 쪽이 남음.
func stun_spirit(s: Spirit, sec: float, _by: Guardian = null) -> void:
	s.stun_left = maxf(s.stun_left, sec)
	s.attacking = false
	spirit_stunned.emit(s, sec)


## 소금 단지: 앞 range_cells 안 같은 줄 잡귀 모두에게 피해 + 뒤로 밀기(등장 자리보다 멀리는 안 밀림).
func salt_burst(g: Guardian, range_cells: float, damage: float, knockback: float) -> void:
	salt_thrown.emit(g, range_cells)
	var from_x := g.center_x() - 0.5
	var spawn_x: float = balance["lane"]["spawn_x_cells"]
	for sp in spirits.duplicate():
		if sp.alive and sp.row == g.row and sp.x > from_x and sp.x <= g.center_x() + range_cells:
			_damage_spirit(sp, damage)
			if sp.alive:
				sp.x = minf(sp.x + knockback, spawn_x)


## 부적을 만드는 수호물인가(야광귀가 노림).
func is_producer(g: Guardian) -> bool:
	for a in guardian_defs[g.def_id]["abilities"]:
		if a["type"] == "produce":
			return true
	return false


## 야광귀: 가진 부적에서 amount까지 훔침(0 아래로는 안 내려감).
func steal_talisman(s: Spirit, amount: int, col: int) -> void:
	var take := mini(amount, talisman)
	if take > 0:
		_add_talisman(-take)
	talisman_stolen.emit(s, take, col)


## 이무기: 위나 아래 옆 줄로(시드 고정 난수, 가장자리면 안쪽으로). 물던 것은 놓음.
func hop_lane(s: Spirit) -> void:
	var options := []
	if s.row > 0:
		options.append(s.row - 1)
	if s.row < rows - 1:
		options.append(s.row + 1)
	if options.is_empty():
		return
	var from := s.row
	s.row = options[_rng.randi_range(0, options.size() - 1)]
	s.attacking = false
	spirit_hopped.emit(s, from)


# --- 마당 3(2026-11-26) ---

## 구미호: 둔갑을 푼다(한 번 풀리면 끝까지 보임).
func reveal_spirit(s: Spirit) -> void:
	if s.hidden:
		s.hidden = false
		spirit_revealed.emit(s)


## 이 수호물의 능력 중 type이 있나.
func guardian_has(g: Guardian, type_name: String) -> bool:
	for a in guardian_defs[g.def_id]["abilities"]:
		if a["type"] == type_name:
			return true
	return false


## 능력 params(첫 번째 것). 없으면 빈 Dictionary.
func guardian_ability(g: Guardian, type_name: String) -> Dictionary:
	for a in guardian_defs[g.def_id]["abilities"]:
		if a["type"] == type_name:
			return a
	return {}


## 화마: 잡귀 앞(왼쪽) range_cells 안, 같은 줄에서 가장 가까운 수호물(걷다 처음 만날 것).
func nearest_guardian_ahead(s: Spirit, range_cells: float) -> Guardian:
	var best: Guardian = null
	for c in cols:
		var g: Guardian = grid[s.row][c]
		if g == null:
			continue
		var gap := s.x - g.center_x()
		if gap >= 0.0 and gap <= range_cells and (best == null or g.col > best.col):
			best = g
	return best


## 화마 불: 수호물에 피해(불에 안 타는 수호물은 0).
func burn_guardian(s: Spirit, g: Guardian, damage: float) -> void:
	fire_breathed.emit(s, g)
	if guardian_defs[g.def_id].get("fireproof", false):
		return
	g.hp -= damage
	guardian_hit.emit(g)
	if g.hp <= 0.0 and g.alive:
		_kill_guardian(g)


## 드므: 잡귀를 sec 동안 꼼짝 못 하게(물에 비친 제 얼굴에 놀람).
func mirror_scare(s: Spirit, g: Guardian, sec: float) -> void:
	s.stun_left = maxf(s.stun_left, sec)
	s.attacking = false
	mirror_scared.emit(s, g, sec)


## 이 칸이 처용탈 둘레(3×3)인가 — 병에 안 걸리고 걸린 병도 낫는다.
func is_warded(row: int, col: int) -> bool:
	for r in range(row - 1, row + 2):
		for c in range(col - 1, col + 2):
			var g := guardian_at(r, c)
			if g != null and g.alive and guardian_has(g, "ward"):
				return true
	return false


## 역신: 수호물을 병들게(처용탈 둘레면 안 걸림). 이미 아프면 시간만 다시 채움.
func infect_guardian(g: Guardian, sec: float, factor: float) -> void:
	if not g.alive or is_warded(g.row, g.col):
		return
	var was := g.sick_left > 0.0
	g.sick_left = maxf(g.sick_left, sec)
	g.sick_factor = minf(g.sick_factor, factor) if was else factor
	if not was:
		guardian_sick_changed.emit(g, true)


var _spread_t := 0.0


## 병: 시간이 지나면 낫고, 처용탈 둘레면 바로 낫고, spread_sec마다 아픈 수호물이 옆 칸(위·아래·왼쪽·오른쪽)으로 옮긴다.
func _tick_sickness() -> void:
	var cfg: Dictionary = balance.get("sickness", {})
	if cfg.is_empty():
		return
	var spread := false
	_spread_t += dt
	if _spread_t >= float(cfg["spread_sec"]):
		_spread_t = 0.0
		spread = true
	var sick: Array = []
	for r in rows:
		for c in cols:
			var g: Guardian = grid[r][c]
			if g == null or g.sick_left <= 0.0:
				continue
			g.sick_left = maxf(g.sick_left - dt, 0.0)
			if is_warded(r, c):
				g.sick_left = 0.0
			if g.sick_left <= 0.0:
				g.sick_factor = 1.0
				guardian_sick_changed.emit(g, false)
			else:
				sick.append(g)
	if spread:
		for g in sick:
			for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
				var n := guardian_at(g.row + d.x, g.col + d.y)
				if n != null and n.sick_left <= 0.0:
					infect_guardian(n, float(cfg["spread_sick_sec"]), g.sick_factor)


## 처용탈: 역신을 뒤로 밀고 잠깐 멈춤(등장 자리보다 멀리는 안 밀림).
func ward_repel(g: Guardian, s: Spirit, knockback: float, stun_sec: float) -> void:
	s.x = minf(s.x + knockback, float(balance["lane"]["spawn_x_cells"]))
	s.stun_left = maxf(s.stun_left, stun_sec)
	s.attacking = false
	ward_repelled.emit(g, s)


## 대적: 위·아래 줄에서 자기 몸 앞(contact 안)에 있는 수호물(세 줄을 함께 밟고 옴).
func side_guardians(s: Spirit) -> Array:
	var out: Array = []
	var contact: float = balance["lane"]["spirit_contact_cells"]
	for r in [s.row - 1, s.row + 1]:
		if r < 0 or r >= rows:
			continue
		for c in cols:
			var g: Guardian = grid[r][c]
			if g == null:
				continue
			var gap := s.x - g.center_x()
			if gap >= -0.5 and gap <= contact:
				out.append(g)
	return out


## 대적 옆 줄 물기.
func bite_side(g: Guardian, damage: float) -> void:
	if not g.alive:
		return
	g.hp -= damage
	guardian_hit.emit(g)
	if g.hp <= 0.0:
		_kill_guardian(g)


## 대적: 머리가 떨어지며 빨라짐.
func shed_heads(s: Spirit, heads_left: int, speed_factor: float) -> void:
	s.speed *= speed_factor
	heads_shed.emit(s, heads_left)


## 감속 걸기. 중첩 없음: 더 강한(작은) 배수만 남기고, 남은 시간은 더 긴 쪽.
func apply_slow(s: Spirit, factor: float, duration_sec: float) -> void:
	s.slow_factor = minf(s.slow_factor, factor)
	s.slow_left = maxf(s.slow_left, duration_sec)


func spawn_drop(kind: DropKind, amount: int, row: int, x: float) -> void:
	var econ: Dictionary = balance["economy"]
	var d := Drop.new()
	d.uid = _new_uid()
	d.kind = kind
	d.amount = amount
	d.row = row
	d.x = x
	d.spawn_time = time_sec
	d.land_time = time_sec
	d.expire_time = d.land_time + econ["drop_lifetime_sec"]
	drops.append(d)
	drop_spawned.emit(d)


# =========================================================
# 내부
# =========================================================

func _tick_waves() -> void:
	while _big_wave_index < _big_waves.size() and _big_waves[_big_wave_index]["time"] <= time_sec:
		big_wave_warning.emit(_big_waves[_big_wave_index]["label"])
		_big_wave_index += 1
	while _spawn_index < _spawns.size() and _spawns[_spawn_index]["time"] <= time_sec:
		var ev: Dictionary = _spawns[_spawn_index]
		_spawn_index += 1
		var lane: int = int(ev["lane"]) if ev.has("lane") else _rng.randi_range(0, rows - 1)
		_spawn_spirit(ev["spirit"], clampi(lane, 0, rows - 1))


func _spawn_spirit(spirit_id: String, row: int, x: float = NAN) -> Spirit:
	var def: Dictionary = spirit_defs[spirit_id]
	var s := Spirit.new()
	s.uid = _new_uid()
	s.def_id = spirit_id
	s.row = row
	s.x = balance["lane"]["spawn_x_cells"] if is_nan(x) else x
	s.prev_x = s.x
	s.max_hp = float(def["hp"])
	s.base_max_hp = s.max_hp
	s.hp = s.max_hp
	s.speed = def["speed_cells_per_sec"]
	s.dps = def["attack_dps"]
	s.base_dps = s.dps
	for ability_def in def.get("abilities", []):
		var ability := AbilityFactory.create(ability_def)
		if ability != null:
			s.abilities.append(ability)
		if ability_def["type"] == "disguise":
			s.hidden = true   # 구미호: 나올 때부터 둔갑
	spirits.append(s)
	spirit_spawned.emit(s)
	return s


## 커지기(그슨대): 크기 배수를 바꾸고, 최대 체력·공격력을 같은 배수로. 늘어난 최대 체력만큼 지금 체력도 늘어난다.
func grow_spirit(s: Spirit, factor: float) -> void:
	var new_max := s.base_max_hp * factor
	s.hp += new_max - s.max_hp
	s.max_hp = new_max
	s.dps = s.base_dps * factor
	s.size_factor = factor


## 분열: 잡귀를 없애고 그 자리에 다른 잡귀 여럿을 낳는다. row_offsets 순서대로 줄을 정함(줄 밖이면 가장자리로).
func split_spirit(s: Spirit, into_id: String, row_offsets: Array) -> void:
	if not s.alive:
		return
	s.alive = false
	spirits.erase(s)
	spirit_split.emit(s)
	for i in row_offsets.size():
		var row := clampi(s.row + int(row_offsets[i]), 0, rows - 1)
		# 같은 줄에 둘 이상이면 살짝 뒤로 벌려 겹치지 않게
		_spawn_spirit(into_id, row, s.x + 0.35 * i)
		extra_spawned += 1


func _tick_economy() -> void:
	# 하늘 부적 없음(2026-11-08 사용자: "액막이랑 하늘에서 떨어지는 부적 둘다 없애는 건어때" → 하늘 부적만 없앰). 남은 일: 안 주운 부적 사라지기
	for d in drops.duplicate():
		if time_sec >= d.expire_time:
			d.alive = false
			drops.erase(d)
			drop_removed.emit(d, false)


func _tick_puddles() -> void:
	for key in puddles.keys():
		if time_sec >= puddles[key]["expire"]:
			puddles.erase(key)
			puddle_changed.emit(key.x, key.y, false)


func _tick_cooldowns() -> void:
	for card_id in card_cooldowns:
		card_cooldowns[card_id] = maxf(card_cooldowns[card_id] - dt, 0.0)


func _tick_guardians() -> void:
	_tick_sickness()
	for r in rows:
		for c in cols:
			var g: Guardian = grid[r][c]
			if g == null:
				continue
			for ability in g.abilities:
				if not g.alive:
					break  # 능력을 다 쓰고 떠난 수호물
				ability.tick(self, g, dt)


func _tick_projectiles() -> void:
	var radius: float = balance["lane"]["spirit_radius_cells"]
	var despawn_x: float = balance["lane"]["projectile_despawn_x_cells"]
	for p in projectiles.duplicate():
		p.prev_x = p.x
		p.x += p.speed * dt
		# 이번 틱에 지나간 구간 [prev_x, x]에 몸이 걸친 같은 줄 잡귀 중 가장 왼쪽을 맞힌다.
		var target: Spirit = null
		for s in spirits:
			if s.row != p.row or not s.alive or s.hidden:
				continue   # 둔갑한 잡귀는 투사체가 지나감
			if s.x + radius >= p.prev_x and s.x - radius <= p.x:
				if target == null or s.x < target.x:
					target = s
		if target != null:
			p.hit = true
			p.x = clampf(target.x - radius, p.prev_x, p.x)  # 맞은 자리(잡귀 몸 앞)
			var factor := 1.0
			for ab in target.abilities:
				factor *= ab.damage_factor(p.element)
			_damage_spirit(target, p.damage * factor)
			if target.alive and p.effects.has("slow_factor"):
				apply_slow(target, p.effects["slow_factor"], p.effects["slow_sec"])
			_remove_projectile(p)
		elif p.x > despawn_x:
			_remove_projectile(p)


func _remove_projectile(p: Projectile) -> void:
	p.alive = false
	projectiles.erase(p)
	projectile_removed.emit(p)


func _damage_spirit(s: Spirit, amount: float) -> void:
	s.hp -= amount
	spirit_hit.emit(s)
	for ability in s.abilities:
		ability.on_damaged(self, s)
		if not s.alive:
			return  # 분열 등으로 이미 사라짐
	if s.hp <= 0.0:
		_kill_spirit(s)


func _kill_spirit(s: Spirit) -> void:
	if not s.alive:
		return
	s.alive = false
	spirits.erase(s)
	spirits_defeated += 1
	spirit_died.emit(s)


func _tick_spirits() -> void:
	var contact: float = balance["lane"]["spirit_contact_cells"]
	for s in spirits.duplicate():
		if not s.alive:
			continue
		s.prev_x = s.x
		if s.slow_left > 0.0:
			s.slow_left -= dt
			if s.slow_left <= 0.0:
				s.slow_left = 0.0
				s.slow_factor = 1.0
		if s.stun_left > 0.0:
			# 꼼짝 못 함(체 구멍 세기): 걷지도 물지도 않음. 능력(커지기 등)은 계속
			s.stun_left = maxf(s.stun_left - dt, 0.0)
			s.attacking = false
			for ability in s.abilities:
				ability.tick(self, s, dt)
			closest_spirit_x = minf(closest_spirit_x, s.x)
			continue
		var blocker := _blocking_guardian(s, contact)
		s.attacking = blocker != null
		var holding := false
		if blocker == null:
			for ab in s.abilities:
				if ab.holds_position(self, s, dt):   # 화마: 멀리서 불 뿜는 동안 제자리
					holding = true
			if not s.alive or result != Result.PLAYING:
				continue
		if blocker != null:
			blocker.hp -= s.dps * s.slow_factor * dt
			guardian_hit.emit(blocker)
			for ga in blocker.abilities:
				ga.on_bitten(self, blocker, s, dt)   # 엄나무 가시·체·처용탈
			if not s.alive:
				continue   # 가시에 찔려 사라짐
			for ab in s.abilities:
				ab.on_bite(self, s, blocker, dt)   # 역신 병 옮기기·대적 세 줄 물기
			if blocker.hp <= 0.0 and blocker.alive:
				_kill_guardian(blocker)
				for ab in s.abilities:
					ab.on_ate_guardian(self, s)   # 불가사리 커지기
		elif s.stun_left <= 0.0 and not holding:
			s.x -= s.speed * s.slow_factor * dt
		# 능력은 걷든 먹든 매 틱(커지기 등). 웅덩이는 칸이 바뀔 때만 남으므로 먹는 중엔 아무 일 없음.
		for ability in s.abilities:
			ability.tick(self, s, dt)
		closest_spirit_x = minf(closest_spirit_x, s.x)
		if blocker == null and s.x <= 0.0:
			_breach(s.row, s.def_id)
			if result != Result.PLAYING:
				return


## 잡귀 바로 앞(왼쪽, contact 안)이나 같은 칸에 있는 수호물.
func _blocking_guardian(s: Spirit, contact: float) -> Guardian:
	var best: Guardian = null
	for c in cols:
		var g: Guardian = grid[s.row][c]
		if g == null or _spirit_can_pass(s, g):
			continue
		var gap := s.x - g.center_x()
		if gap >= -0.5 and gap <= contact:
			if best == null or g.col > best.col:
				best = g
	return best


## 잡귀 능력(뛰어넘기 등)으로 이 수호물을 지나갈 수 있나.
func _spirit_can_pass(s: Spirit, g: Guardian) -> bool:
	if s.hidden:
		return true   # 둔갑한 구미호: 사람인 척 수호물을 그냥 지나감(2026-11-26 사용자: "1번이랑 2번 진행해줘")
	for ability in s.abilities:
		if ability.can_pass(guardian_defs[g.def_id]):
			return true
	return false


## 화면용: 이 잡귀가 지금 수호물 위를 넘어가는 중인가(칸 안에 막지 않는 수호물이 있음).
func is_leaping(s: Spirit) -> bool:
	var col := int(floor(s.x))
	if col < 0 or col >= cols:
		return false
	var g: Guardian = grid[s.row][col]
	return g != null and not s.hidden and _spirit_can_pass(s, g)   # 둔갑은 뛰어넘지 않고 걸어서 지나감


func _kill_guardian(g: Guardian) -> void:
	g.alive = false
	grid[g.row][g.col] = null
	guardian_died.emit(g)


## 잡귀가 담장에 닿으면 바로 패배(2026-11-08: 자동 비상 부적 대신 플레이어가 쓰는 액막이).
func _breach(row: int, by: String = "") -> void:
	breached_by = by
	_end(false, row)


## 플레이어 조작: 액막이 — 고른 줄의 모든 잡귀에게 큰 피해(보통 잡귀는 사라지고 우두머리는 크게 다침). 판마다 횟수 제한.
func use_amakki(row: int) -> bool:
	if result != Result.PLAYING or amakki_left <= 0 or row < 0 or row >= rows:
		return false
	amakki_left -= 1
	amakki_used.emit(row)
	var dmg := float(balance["amakki"]["damage"])
	for s in spirits.duplicate():
		if s.alive and s.row == row:
			_damage_spirit(s, dmg)
	return true


func _end(won: bool, row: int) -> void:
	result = Result.WON if won else Result.LOST
	breached_row = row
	battle_ended.emit(won, row)


func _add_talisman(delta: int) -> void:
	talisman += delta
	talisman_changed.emit(talisman)


func _new_uid() -> int:
	_next_uid += 1
	return _next_uid
