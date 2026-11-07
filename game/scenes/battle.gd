extends Node2D
## 전투 씬: BattleSim을 고정 틱으로 돌리고, 입력을 sim 조작(place / collect_drop)으로 바꾼다.
## 그리기는 view/(BattleView, Hud)가 한다.

const DEFAULT_STAGE := "stage_01"
const MAX_TICKS_PER_FRAME := 8   # 프레임이 크게 늦어져도 한 번에 따라잡는 최대 틱 수

var sim: BattleSim
var lay: BattleLayout
var view: BattleView
var hud: Hud
var selected_card := ""
var stage_id := ""
var _acc := 0.0


func _ready() -> void:
	stage_id = GameState.current_stage_id if GameState.current_stage_id != "" else DEFAULT_STAGE
	sim = BattleSim.new(DataDB.all, DataDB.get_stage(stage_id))
	var vp := get_viewport().get_visible_rect().size
	lay = BattleLayout.new(DataDB.layout, sim.rows, sim.cols, vp, _safe_left_px(vp))

	view = BattleView.new()
	add_child(view)
	view.setup(sim, lay)

	var ui := CanvasLayer.new()
	add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	hud.setup(sim, lay)
	view.collect_target = hud.talisman_target()
	hud.card_pressed.connect(_on_card_pressed)
	hud.retry_pressed.connect(func(): get_tree().reload_current_scene())
	hud.next_pressed.connect(_go_next)
	hud.select_pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/stage_select.tscn"))
	sim.battle_ended.connect(_on_battle_ended)


func _process(delta: float) -> void:
	_acc += delta
	var n := 0
	while _acc >= sim.dt and n < MAX_TICKS_PER_FRAME:
		sim.tick()
		_acc -= sim.dt
		n += 1
	if n == MAX_TICKS_PER_FRAME:
		_acc = minf(_acc, sim.dt)
	view.alpha = clampf(_acc / sim.dt, 0.0, 1.0)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if sim.result != BattleSim.Result.PLAYING:
		return
	var pos: Vector2 = event.position
	var drop_uid := view.drop_at(pos)
	if drop_uid >= 0:
		sim.collect_drop(drop_uid)
		get_viewport().set_input_as_handled()
		return
	var cell := lay.px_to_cell(pos)
	if selected_card == "" or cell.x < 0:
		_select("")
		return
	if selected_card == UiStyle.REMOVE_TOOL:
		if sim.remove_guardian(cell.x, cell.y):
			_select("")
		get_viewport().set_input_as_handled()
		return
	match sim.can_place(selected_card, cell.x, cell.y):
		BattleSim.PlaceError.OK:
			sim.place(selected_card, cell.x, cell.y)
			_select("")
		BattleSim.PlaceError.NOT_ENOUGH_TALISMAN:
			hud.shake_talisman()
		_:
			pass  # 차 있는 칸 등: 선택 유지, 다른 칸을 누르면 된다
	get_viewport().set_input_as_handled()


func _on_battle_ended(won: bool, _row: int) -> void:
	_select("")
	var number := DataLoader.stage_number(stage_id)
	var names: Array = []
	if won:
		SaveManager.mark_cleared(stage_id)
		for id in DataLoader.unlocks_after(number, DataDB.guardians):
			names.append(DataDB.guardians[id]["name"])
	hud.show_result(won, {"has_next": DataDB.next_stage_id(stage_id) != "", "unlocked_names": names})


func _go_next() -> void:
	GameState.current_stage_id = DataDB.next_stage_id(stage_id)
	get_tree().reload_current_scene()


func _on_card_pressed(card_id: String) -> void:
	if sim.result != BattleSim.Result.PLAYING:
		return
	_select("" if selected_card == card_id else card_id)
	if selected_card != "" and selected_card != UiStyle.REMOVE_TOOL and sim.talisman < int(sim.guardian_defs[card_id]["cost"]):
		hud.shake_talisman()


func _select(card_id: String) -> void:
	selected_card = card_id
	hud.set_selected(card_id)
	view.set_selected_card(card_id)


## 왼쪽 노치(안전 영역 밖) 폭을 화면 좌표로. 모바일에서만.
func _safe_left_px(vp: Vector2) -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x <= 0:
		return 0.0
	return safe.position.x * vp.x / float(win.x)
