extends SceneTree
## 흐름 점검: 사람이 누르는 순서대로 실제 장면을 넘기며(SceneFader 그대로) 넘어갈 때마다 상태를 확인한다.
## 봇·GUT 테스트는 판마다 새로 시작해서 "이기고 → 다음 마당"처럼 이어 가는 흐름을 타지 않는다
## (2026-11-11 "다음 마당"으로 넘어간 2판에 장승이 없던 버그가 그래서 안 잡혔음 → 2026-11-12 사용자: "흐름점검 진행하자").
## 판은 실제로 싸우지 않고 바로 이기거나 지게 한다 — 보는 것은 화면 사이의 상태다.
## 실행(저장소 루트): GODOT --headless --path game -s res://tests/flow/flow_walk.gd   (종료 코드 0 = 문제 없음)
##   끝에 `-- <폴더>`를 주고 xvfb로 돌리면 고비마다 화면도 저장한다.
## 저장은 user://flow_walk_save.json만 쓴다(진짜 저장을 건드리지 않음).

const SAVE := "user://flow_walk_save.json"
const MAIN := "res://scenes/main_menu.tscn"
const SELECT := "res://scenes/stage_select.tscn"
const BATTLE := "res://scenes/battle.tscn"
const LOADOUT := "res://scenes/loadout.tscn"
const CODEX := "res://scenes/codex.tscn"
const TIMEOUT_MSEC := 8000

var fails: PackedStringArray = []
var checks := 0
var shots_dir := ""
var db: Node
var sm: Node
var gs: Node
var fader: Node
var audio: Node


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, what: String) -> void:
	checks += 1
	if not cond:
		fails.append(what)
		print("FLOW 문제: ", what)


func eq(a: Variant, b: Variant, what: String) -> void:
	ok(a == b, "%s (나온 것 %s / 기대 %s)" % [what, str(a), str(b)])


func frames(n: int) -> void:
	for i in n:
		await process_frame


## 전환이 끝나고 그 장면이 떠 있을 때까지 기다린다.
func wait_scene(path: String, why: String) -> bool:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < TIMEOUT_MSEC:
		await process_frame
		if not fader.busy and current_scene != null and current_scene.scene_file_path == path:
			await frames(3)
			return true
	ok(false, "%s: %s 화면으로 안 넘어감(지금 %s)" % [why, path.get_file(), current_scene.scene_file_path.get_file() if current_scene else "없음"])
	return false


func button(under: Node, text: String) -> Button:
	if under == null:
		return null
	for b in under.find_children("*", "Button", true, false):
		if b.text == text or b.text == Lang.t(text):   # 영어로 돌려도(AEKMAGI_LANG=en) 같은 버튼을 찾음
			return b
	return null


func shot(name: String) -> void:
	if shots_dir != "":
		await frames(20)
		root.get_texture().get_image().save_png(shots_dir.path_join(name + ".png"))


## 어느 화면이든 늘 지켜져야 하는 것.
func common(where: String) -> void:
	ok(not paused, "%s: 멈춘 채로 남음" % where)
	eq(Engine.time_scale, 1.0, "%s: 게임 속도가 원래대로가 아님" % where)
	# 판 화면이면 그 마당 곡, 다른 화면은 첫 화면 곡(2026-11-26 마당마다 곡)
	var yard := ""
	if current_scene != null and "sim" in current_scene and current_scene.sim != null:
		yard = str(current_scene.sim.stage.get("yard", "folk"))
	eq(audio.music_name, audio.music_for("autoplay", yard), "%s: 배경음이 기본 곡이 아님" % where)


## 지금 튜토리얼 판에 들어가면 안내가 또 나오나(view/tutorial_view.gd should_show와 같은 조건 —
## 이 스크립트는 자동 로드보다 먼저 컴파일돼서 그 스크립트를 타입으로 직접 못 부름).
func tutorial_would_show() -> bool:
	var t := str(db.tutorial.get("stage", ""))
	return t != "" and not sm.is_cleared(t) and not sm.is_tutorial_done()


func lesson_stage(id: String) -> bool:
	for l in db.tutorial.get("lessons", []):
		if l["stage"] == id:
			return true
	return false


func expected_cards(id: String) -> Array:
	return db.get_stage(id)["cards"]


func needs_loadout(id: String) -> bool:
	return expected_cards(id).size() > int(db.balance["loadout_max"])


## 전투 화면에 들어온 직후 확인. cards: 이 판에 들고 와야 할 카드.
func check_battle(id: String, cards: Array, why: String) -> Node:
	var b := current_scene
	var n := DataLoader.stage_number(id)
	common("%s %s" % [why, id])
	eq(gs.current_stage_id, id, "%s: 판 번호" % why)
	eq(b.sim.stage["id"], id, "%s: 전투가 돌리는 판" % why)
	eq(Array(b.sim.stage["cards"]), cards, "%s %s: 카드바의 카드" % [why, id])
	var bar: Array = []
	for c in b.hud.find_children("*", "CardView", true, false):
		if not str(c.card_id).begins_with("@"):
			bar.append(c.card_id)
	eq(bar, cards, "%s %s: 화면에 보이는 카드" % [why, id])
	eq(b.view.yard, db.layout["yards"][str(db.get_stage(id).get("yard", "folk"))], "%s %s: 마당 배경" % [why, id])
	eq(b.sim.result, BattleSim.Result.PLAYING, "%s %s: 시작하자마자 끝나 있음" % [why, id])
	# 튜토리얼이 뜨는 판은 연습용 액막이가 더 있음(안내가 끝나면 거둠)
	var bonus := int(b.tutorial.cfg.get("bonus_amakki", 0)) if b.tutorial != null else 0
	eq(b.sim.amakki_left, int(db.balance["amakki"]["charges"]) + bonus, "%s %s: 액막이가 새로 채워지지 않음" % [why, id])
	ok(b.hud.result_panel == null, "%s %s: 앞 판 결과 창이 남아 있음" % [why, id])
	if not lesson_stage(id):   # 짧은 안내는 소개를 닫은 뒤에 뜨므로 여기선 안 봄(handle_intro 뒤에 봄)
		eq(b.tutorial != null, id == str(db.tutorial.get("stage", "")) and not sm.is_tutorial_done(), "%s %s: 튜토리얼이 뜨는 판인가" % [why, id])
	return b


## 새 잡귀·새 수호물이 있는 판이면 소개가 떠야 하고, 닫으면 다시 안 떠야 한다. first: 이 판에 처음 들어온 것인가.
func handle_intro(b: Node, id: String, first: bool) -> void:
	var n := DataLoader.stage_number(id)
	var news: Array = []
	if id != str(db.tutorial.get("stage", "")):
		for g in expected_cards(id):
			if int(db.guardians[g]["unlock_stage"]) == n:
				news.append(g)
		for ev in db.get_stage(id)["spawns"]:
			if int(db.spirits[ev["spirit"]].get("first_stage", 0)) == n and not news.has(ev["spirit"]):
				news.append(ev["spirit"])
	if first and not news.is_empty():
		ok(b.intro != null, "%s: 새로 나오는 것(%s)이 있는데 소개가 안 뜸" % [id, ", ".join(news)])
	if not first:
		ok(b.intro == null, "%s: 이미 본 소개가 또 뜸" % id)
	if b.intro != null:
		var t0: float = b.sim.time_sec
		await frames(10)
		eq(b.sim.time_sec, t0, "%s: 소개를 읽는 동안 판이 흘러감" % id)
		var shown: Array = []
		for e in b.intro.entries:
			shown.append(e["id"])
		for x in news:
			ok(shown.has(x), "%s: 소개에 %s가 빠짐" % [id, x])
		for attempt in 10:   # 소개가 여러 장이면 한 장씩 넘김
			if b.intro == null or not is_instance_valid(b.intro):
				break
			var bt := button(b.intro, "알겠어요")
			if bt == null:
				ok(false, "%s: 소개 창에 닫는 버튼이 없음" % id)
				b.intro.close()
				break
			bt.pressed.emit()
			await frames(30)
		ok(b.intro == null, "%s: 소개를 닫았는데 안 닫힘" % id)
		for x in shown:
			ok(sm.has_seen_intro(x), "%s: %s 소개를 봤다고 저장되지 않음" % [id, x])
	await frames(5)


func force_end(b: Node, won: bool) -> void:
	await frames(20)
	ok(b.sim.time_sec > 0.0, "%s: 판이 흐르지 않음(소개를 닫은 뒤에도)" % b.stage_id)
	if won:
		b.sim._end(true, -1)
	else:
		b.sim._breach(2, "egg_ghost")
	await frames(3)
	ok(b.hud.result_panel != null, "%s: 결과 창이 안 뜸" % b.stage_id)


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		shots_dir = args[0]
		DirAccess.make_dir_recursive_absolute(shots_dir)
	db = root.get_node("DataDB")
	sm = root.get_node("SaveManager")
	gs = root.get_node("GameState")
	fader = root.get_node("SceneFader")
	audio = root.get_node("Audio")
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	sm.save_path = SAVE
	sm.load_save()
	gs.clear()
	var order: Array = db.stage_order
	var last: String = order[-1]

	# ── 1. 처음 켠 사람: 첫 화면 → 마당 고르기 ─────────────────────────────
	fader.go_to(MAIN)
	if not await wait_scene(MAIN, "시작"):
		return _finish()
	common("첫 화면")
	current_scene.start_button.pressed.emit()
	if not await wait_scene(SELECT, "첫 화면의 시작 버튼"):
		return _finish()
	var sel := current_scene
	common("마당 고르기(처음)")
	eq(sel.next_stage, order[0], "처음엔 다음에 할 마당이 1판")
	for id in sel.slots:
		eq(sel.slots[id].disabled, id != order[0], "처음엔 1판만 열림(%s)" % id)
	await shot("01_select_first")

	# ── 2. 1판부터 마지막 판까지 "다음 마당"으로 이어 가기 ───────────────────
	sel.slots[order[0]].pressed.emit()
	if not await wait_scene(BATTLE, "1판 칸"):
		return _finish()
	var chosen_for := {}   # 출진 준비를 거친 판 → 고른 카드
	for i in order.size():
		var id: String = order[i]
		var cards: Array = chosen_for.get(id, expected_cards(id))
		var b := check_battle(id, cards, "이어 가기")
		await handle_intro(b, id, true)
		if lesson_stage(id):
			await frames(3)
			ok(b.tutorial != null, "%s 첫 판: 소개를 닫은 뒤 짧은 안내가 뜸" % id)
			eq(b.sim.amakki_left, int(db.balance["amakki"]["charges"]), "%s: 짧은 안내엔 연습용 액막이 없음" % id)
		if i == 1:
			await shot("02_stage02_after_next")
		if i == 2:
			# 처음 온 판에서 먼저 한 번 짐 → 다시 하기: 안 지킨 채로 남고, 다음 판은 잠긴 채, 소개는 다시 안 뜸
			await force_end(b, false)
			ok(not sm.is_cleared(id), "%s: 졌는데 지킨 것으로 저장됨" % id)
			ok(not sm.is_unlocked(order[i + 1], order), "%s를 못 지켰는데 다음 판이 열림" % id)
			button(b.hud.result_panel, "다시 하기").pressed.emit()
			if not await wait_scene(BATTLE, "%s 진 뒤 '다시 하기'" % id):
				return _finish()
			ok(current_scene != b, "%s: '다시 하기'가 새 판을 띄움" % id)
			b = check_battle(id, cards, "지고 다시 하기")
			await handle_intro(b, id, false)
		if i % 3 == 0:
			# 긴장 곡(큰 웨이브 경고)으로 바뀐 채로 판이 끝나도 다음 화면은 기본 곡이어야 함
			await frames(5)
			b.sim.big_wave_warning.emit("백귀야행이 몰려온다!")
			await frames(5)
			eq(audio.music_name, audio.music_for("tense", str(b.sim.stage.get("yard", "folk"))), "%s: 큰 웨이브 경고에 긴장 곡" % id)
		await force_end(b, true)
		eq(sm.get_stars(id, db.balance["stars"].size()).size(), db.balance["stars"].size(), "%s: 별 기록" % id)
		ok(sm.get_stars(id, db.balance["stars"].size())[0], "%s: 이겼으니 첫 별(마당 지키기)" % id)
		ok(sm.is_cleared(id), "%s: 이겼는데 지킨 것으로 저장되지 않음" % id)
		ok(b.sim.amakki_left <= int(db.balance["amakki"]["charges"]), "%s: 판이 끝났는데 연습용 액막이가 남아 있음" % id)
		ok(not tutorial_would_show() or id != order[0], "1판을 이긴 뒤엔 튜토리얼이 다시 안 나옴")
		var texts: Array = []
		for l in b.hud.result_panel.find_children("*", "Label", true, false):
			texts.append(l.text)
		for g in DataLoader.unlocks_after(DataLoader.stage_number(id), db.guardians):
			ok(texts.has(db.guardians[g]["name"]), "%s 결과 창: 새 수호물 %s가 안 보임" % [id, g])
		var yard_now := str(db.get_stage(id).get("yard", "folk"))
		var end_kind := "win"
		if id == last:
			end_kind = "all_done"
		elif str(db.get_stage(order[i + 1]).get("yard", "folk")) != yard_now:
			end_kind = "yard_done"
		eq(b.hud.result_kind, end_kind, "%s 결과 창: 그냥 이김 / 마당의 마지막 / 게임의 마지막" % id)
		var sub_ok := false
		for t in texts:
			if end_kind == "all_done" or str(t).contains(str(db.layout["yards"][yard_now]["name"])):
				sub_ok = true
			ok(not str(t).contains("{"), "%s 결과 창: 채울 자리가 남은 글 '%s'" % [id, t])
		ok(sub_ok, "%s 결과 창: 그 마당 이름이 안 나옴" % id)
		var next_btn := button(b.hud.result_panel, "다음 마당")
		eq(next_btn != null, id != last, "%s 결과 창: '다음 마당' 버튼이 있어야 하나" % id)
		ok(button(b.hud.result_panel, "마당 고르기") != null, "%s 결과 창: '마당 고르기' 버튼" % id)
		if id == last:
			await shot("03_last_stage_result")
			break
		var nxt: String = order[i + 1]
		# 사람은 연출이 끝나기 전에도 누른다 — 짝수 판은 바로, 홀수 판은 연출이 끝난 뒤
		if i % 2 == 1:
			await frames(150)
		if i == int(order.size() / 2) - 1:
			# 마당이 바뀌는 지점: '다음 마당' 대신 마당 고르기로 나가 보면 새 마당 탭이 열려 있고 거기서 들어감
			button(b.hud.result_panel, "마당 고르기").pressed.emit()
			if not await wait_scene(SELECT, "%s 결과 창의 '마당 고르기'" % id):
				return _finish()
			var mid := current_scene
			common("마당 고르기(%s까지 지킨 뒤)" % id)
			eq(mid.next_stage, nxt, "다음에 할 마당")
			eq(mid.current_yard, str(db.get_stage(nxt).get("yard", "folk")), "다음에 할 마당이 있는 탭으로 시작")
			ok(mid.slots.has(nxt) and not mid.slots[nxt].disabled, "%s 칸이 열려 있음" % nxt)
			eq(mid.bg.texture.resource_path, load("res://view/battle_view.gd").yard_bg_path(db.layout["yards"][mid.current_yard]), "마당 고르기 배경이 그 마당 그림")
			await shot("03b_select_new_yard")
			mid.slots[nxt].pressed.emit()
			mid.slots[nxt].pressed.emit()   # 두 번 눌러도 한 번만
		else:
			next_btn.pressed.emit()
			next_btn.pressed.emit()   # 급하게 두 번 눌러도 한 판만 넘어가야 함
		if needs_loadout(nxt):
			if not await wait_scene(LOADOUT, "%s → %s '다음 마당'" % [id, nxt]):
				return _finish()
			var lo := current_scene
			common("출진 준비 %s" % nxt)
			eq(lo.stage_id, nxt, "출진 준비가 보여 주는 판")
			eq(lo.tiles.size(), expected_cards(nxt).size(), "출진 준비 %s: 고를 수 있는 카드 수" % nxt)
			eq(lo.chosen.size(), int(db.balance["loadout_max"]), "출진 준비 %s: 추천으로 꽉 차 있음" % nxt)
			for g in expected_cards(nxt):
				if int(db.guardians[g]["unlock_stage"]) == DataLoader.stage_number(nxt):
					ok(lo.tiles.has(g), "출진 준비 %s: 방금 받은 %s를 고를 수 있어야 함" % [nxt, g])
			chosen_for[nxt] = expected_cards(nxt).filter(func(c): return lo.chosen.has(c))
			if chosen_for.size() == 1:
				await shot("04_first_loadout_after_next")
			lo.go_button.pressed.emit()
			lo.go_button.pressed.emit()
		if not await wait_scene(BATTLE, "%s → %s" % [id, nxt]):
			return _finish()

	# ── 3. 마지막 판을 지킨 뒤: 마당 고르기로 ─────────────────────────────
	button(current_scene.hud.result_panel, "마당 고르기").pressed.emit()
	if not await wait_scene(SELECT, "마지막 판 결과 창의 '마당 고르기'"):
		return _finish()
	sel = current_scene
	common("마당 고르기(다 지킨 뒤)")
	eq(sel.next_stage, "", "다 지켰으면 다음에 할 마당이 없음")
	eq(sel.current_yard, str(db.get_stage(last).get("yard", "folk")), "다 지킨 뒤엔 마지막 마당 탭")
	for id in sel.slots:
		ok(not sel.slots[id].disabled, "다 지킨 뒤 %s 칸이 잠겨 있음" % id)
	for id in sel.lineup:
		eq(sel.lineup[id].modulate, Color.WHITE, "다 지킨 뒤 수호물 줄의 %s가 아직 그림자" % id)
	for y in sel.tabs:
		ok(not sel.tabs[y].disabled, "다 지킨 뒤 %s 탭이 잠겨 있음" % y)
	await shot("05_select_all_cleared")

	# ── 4. 다시 하기·멈춤 메뉴 ──────────────────────────────────────────
	var first_yard: String = sel.yard_ids[0]
	sel.tabs[first_yard].pressed.emit()
	await frames(5)
	var replay: String = order[4]
	ok(sel.slots.has(replay), "%s 탭을 누르면 %s 칸이 보임" % [first_yard, replay])
	sel.slots[replay].pressed.emit()
	if not await wait_scene(BATTLE, "지킨 판 %s 다시 들어가기" % replay):
		return _finish()
	var b2 := check_battle(replay, expected_cards(replay), "지킨 판 다시")
	await handle_intro(b2, replay, false)
	await frames(10)
	b2.hud.fast_button.pressed.emit()
	ok(gs.fast_forward, "빨리 감기 켜짐")
	b2.open_menu()
	ok(paused, "멈춤 메뉴를 열면 멈춤")
	button(b2.hud.pause_menu, "다시 하기").pressed.emit()
	if not await wait_scene(BATTLE, "멈춤 메뉴의 '다시 하기'"):
		return _finish()
	ok(current_scene != b2, "'다시 하기'가 새 판을 띄움")
	b2 = check_battle(replay, expected_cards(replay), "멈춤 메뉴 다시 하기")
	ok(gs.fast_forward, "다시 해도 빨리 감기가 켜진 채")
	b2.hud.fast_button.pressed.emit()
	await frames(10)
	b2.open_menu()
	button(b2.hud.pause_menu, "마당 고르기").pressed.emit()
	if not await wait_scene(SELECT, "멈춤 메뉴의 '마당 고르기'"):
		return _finish()
	common("멈춤 메뉴에서 나온 마당 고르기")
	sel = current_scene

	# ── 5. 출진 준비에서 카드를 바꾸고 → 지고 → 다시 하기 ────────────────────
	var big := ""
	for id in order:
		if needs_loadout(id):
			big = id
	ok(big != "", "카드가 많은 판이 있음")
	sel.tabs[str(db.get_stage(big).get("yard", "folk"))].pressed.emit()
	await frames(5)
	sel.slots[big].pressed.emit()
	if not await wait_scene(LOADOUT, "%s 칸" % big):
		return _finish()
	var lo2 := current_scene
	var out_card := ""
	for c in expected_cards(big):
		if not lo2.chosen.has(c):
			out_card = c
	var drop_card: String = lo2.chosen[2]
	lo2.toggle(drop_card)
	lo2.toggle(out_card)
	var custom: Array = expected_cards(big).filter(func(c): return lo2.chosen.has(c))
	ok(custom.has(out_card) and not custom.has(drop_card), "출진 준비에서 %s를 빼고 %s를 넣음" % [drop_card, out_card])
	lo2.go_button.pressed.emit()
	if not await wait_scene(BATTLE, "출진"):
		return _finish()
	var b3 := check_battle(big, custom, "바꾼 카드로 출진")
	await handle_intro(b3, big, false)
	await force_end(b3, false)
	ok(button(b3.hud.result_panel, "다시 하기") != null, "진 결과 창: '다시 하기'")
	ok(button(b3.hud.result_panel, "다음 마당") == null, "진 결과 창엔 '다음 마당'이 없음")
	ok(b3.hud.result_hint != null and b3.hud.result_hint.text != "", "진 결과 창: 왜 졌는지 한 줄")
	await shot("06_lost_with_custom_cards")
	button(b3.hud.result_panel, "다시 하기").pressed.emit()
	if not await wait_scene(BATTLE, "진 뒤 '다시 하기'"):
		return _finish()
	ok(current_scene != b3, "진 뒤 '다시 하기'가 새 판을 띄움")
	b3 = check_battle(big, custom, "진 뒤 다시 하기(고른 카드 유지)")
	await frames(10)
	b3.open_menu()
	button(b3.hud.pause_menu, "처음 화면").pressed.emit()
	if not await wait_scene(MAIN, "멈춤 메뉴의 '처음 화면'"):
		return _finish()
	common("멈춤 메뉴에서 나온 첫 화면")
	ok(current_scene.resume_panel == null, "메뉴로 스스로 나왔는데 '하던 판' 창이 뜸")

	# ── 5b. 판 도중에 꺼짐(튕김) → 다시 켜면 그 판을 다시 할지 물음 → 같은 카드로 처음부터 ─────────
	gs.start_stage(big, PackedStringArray(custom))
	fader.go_to(BATTLE)
	if not await wait_scene(BATTLE, "꺼지기 전 판"):
		return _finish()
	await handle_intro(current_scene, big, false)
	await frames(10)
	fader.go_to(MAIN)   # 판이 끝나지도, 메뉴로 나가지도 않은 채 사라짐 = 앱이 꺼짐
	if not await wait_scene(MAIN, "꺼짐 뒤 첫 화면"):
		return _finish()
	sm.load_save()   # 다시 켬
	gs.clear()
	fader.go_to(MAIN)
	if not await wait_scene(MAIN, "다시 켠 첫 화면"):
		return _finish()
	var rp: Control = current_scene.resume_panel
	ok(rp != null, "판 도중에 꺼졌는데 다시 켜도 '하던 판' 창이 안 뜸")
	if rp == null:
		return _finish()
	await shot("07_resume_prompt")
	rp.yes_button.pressed.emit()
	if not await wait_scene(BATTLE, "'하던 판' 창의 다시 하기"):
		return _finish()
	var b4 := check_battle(big, custom, "꺼진 뒤 다시 하기(고른 카드 그대로)")
	await handle_intro(b4, big, false)
	await frames(10)
	b4.open_menu()
	button(b4.hud.pause_menu, "처음 화면").pressed.emit()
	if not await wait_scene(MAIN, "다시 한 판에서 '처음 화면'"):
		return _finish()
	ok(current_scene.resume_panel == null, "다시 한 판에서 메뉴로 나왔는데 '하던 판' 창이 또 뜸")
	common("다시 한 판에서 나온 첫 화면")

	# ── 6. 껐다 켬: 저장에서 다시 읽어도 그대로 ─────────────────────────────
	var before: Dictionary = sm.data.duplicate(true)
	sm.load_save()
	gs.clear()
	eq(sm.data["cleared_stages"].size(), order.size(), "껐다 켠 뒤 지킨 판 수")
	ok(not tutorial_would_show(), "껐다 켠 뒤에도 튜토리얼이 다시 안 나옴")
	eq(sm.total_stars(), _stars_in(before), "껐다 켠 뒤 별 수")
	for x in before["seen_intros"]:
		ok(sm.has_seen_intro(x), "껐다 켠 뒤 %s 소개 본 기록" % x)
	# 도감 왕복: 다 지킨 뒤엔 수호물이 모두 열려 있고, 소개를 본 잡귀도 열려 있음
	current_scene.codex_button.pressed.emit()
	if not await wait_scene(CODEX, "첫 화면의 도감 버튼"):
		return _finish()
	var cx := current_scene
	common("도감")
	for g in db.guardians:
		ok(cx.is_met(g), "도감: 다 지켰는데 수호물 %s가 ???" % g)
	for x in before["seen_intros"]:
		ok(cx.is_met(x), "도감: 소개를 본 %s가 ???" % x)
	for id in cx.tiles:
		cx.select(id)   # 하나씩 눌러 봐도 오류가 없어야 함
		await frames(1)
	button(cx, "처음으로").pressed.emit()
	if not await wait_scene(MAIN, "도감의 '처음으로'"):
		return _finish()
	current_scene.start_button.pressed.emit()
	if not await wait_scene(SELECT, "껐다 켠 뒤 시작 버튼"):
		return _finish()
	eq(current_scene.next_stage, "", "껐다 켠 뒤에도 다 지킨 상태")
	_finish()


func _stars_in(data: Dictionary) -> int:
	var n := 0
	for id in data.get("stars", {}):
		for s in data["stars"][id]:
			if s:
				n += 1
	return n


func _finish() -> void:
	paused = false
	Engine.time_scale = 1.0
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE))
	print("FLOW 확인 %d개, 문제 %d개" % [checks, fails.size()])
	for f in fails:
		print("FLOW  - ", f)
	quit(1 if not fails.is_empty() else 0)
