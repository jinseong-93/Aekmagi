class_name IntroCard
extends ColorRect
## 새 잡귀·새 수호물 소개(로드맵 2c, 2026-11-09 사용자: "메인에 올리고 2c 진행해줘").
## 그 마당에 처음 들어갈 때 판 시작 전에 한 장(잡귀·수호물이 둘 다 새로우면 둘 다). 닫을 때까지 판은 흐르지 않는다(battle.gd가 틱을 멈춤).
## 한 번 본 소개는 저장(SaveManager seen_intros) — 다시 하는 판엔 안 나옴. 1스테이지는 튜토리얼이 맡으므로 없음.

signal closed

const PAPER := Color("#f1e2bf")
const INK := Color("#3a2418")
const SEAL := Color("#b8322a")
const W := 760.0
const ICON := 120.0

var entries: Array = []   # [{kind: "spirit"|"guardian", id}]
var panel: Panel


## 이 마당에서 처음 보여 줄 소개 목록(이미 본 것·튜토리얼 판·분열로만 나오는 잡귀는 뺌).
static func entries_for(stage_id: String, stage: Dictionary, defs: Dictionary, tutorial_stage: String) -> Array:
	var out: Array = []
	if stage_id == tutorial_stage or DataLoader.is_challenge(stage_id):   # 도전 판엔 새 얼굴이 없음
		return out
	var number := DataLoader.stage_number(stage_id)
	var seen_spirits: Array = []
	for ev in stage.get("spawns", []):
		var sid: String = ev["spirit"]
		if seen_spirits.has(sid):
			continue
		seen_spirits.append(sid)
		if int(defs["spirits"][sid]["first_stage"]) == number and not SaveManager.has_seen_intro(sid):
			out.append({"kind": "spirit", "id": sid})
	for gid in stage.get("cards", []):
		if int(defs["guardians"][gid]["unlock_stage"]) == number and number > 1 and not SaveManager.has_seen_intro(gid):
			out.append({"kind": "guardian", "id": gid})
	return out


func setup(list: Array, defs: Dictionary, vp: Vector2, speed: float) -> void:
	entries = list
	color = Color(0, 0, 0, 0.55)
	size = vp
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 90   # 카드바·안내 위, 멈춤 메뉴(100) 아래
	panel = Panel.new()
	panel.add_theme_stylebox_override("panel", UiStyle.paper_panel(PAPER))
	add_child(panel)
	var pad := UiStyle.panel_pad()
	var y := pad
	for e in entries:
		var is_spirit: bool = e["kind"] == "spirit"
		var def: Dictionary = defs["spirits" if is_spirit else "guardians"][e["id"]]
		var tag := UiStyle.label(Lang.t("새 잡귀") if is_spirit else Lang.t("새 수호물"), 26, SEAL if is_spirit else Color("#8a5a10"), 0)
		tag.position = Vector2(pad + ICON + 28, y)
		panel.add_child(tag)
		var icon := UiStyle.char_icon(e["id"], ICON)
		icon.position = Vector2(pad, y + 4)
		panel.add_child(icon)
		var nm := UiStyle.label(def["name"], 44, INK, 0)
		nm.position = Vector2(pad + ICON + 28, y + 30)
		panel.add_child(nm)
		var tx := pad + ICON + 28
		var tw := W - tx - pad
		var stats := Hud.stat_line(def, is_spirit, speed) + Lang.t(" · 체력 %d") % int(def["hp"])
		var st := UiStyle.label(stats, 22, Color(INK, 0.7), 0)
		st.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		st.position = Vector2(tx, y + 92)
		st.size = Vector2(tw, 30)
		UiStyle.fit_label(st)   # 영어 수치 줄이 창을 넘지 않게
		panel.add_child(st)
		var desc_text := UiStyle.wrap_words(def["desc"], UiStyle.FONT_REGULAR, 26, tw)
		var desc := UiStyle.label(desc_text, 26, INK, 0)
		desc.add_theme_font_override("font", UiStyle.FONT_REGULAR)
		desc.position = Vector2(tx, y + 126)
		panel.add_child(desc)
		var dh := UiStyle.FONT_REGULAR.get_multiline_string_size(desc_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).y
		y += maxf(ICON + 20.0, 126.0 + dh) + 28.0
	var ok := Hud.make_button(Lang.t("알겠어요"), UiStyle.GOLD)
	ok.position = Vector2((W - ok.size.x) * 0.5, y + 4)
	ok.pressed.connect(close)
	panel.add_child(ok)
	panel.size = Vector2(W, y + ok.size.y + pad)
	panel.position = (vp - panel.size) * 0.5
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.9, 0.9)
	modulate.a = 0.0
	var t := create_tween().set_parallel()
	t.tween_property(self, "modulate:a", 1.0, 0.18)
	t.tween_property(panel, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func close() -> void:
	if is_queued_for_deletion():
		return
	Audio.play_sfx("ui_tap")
	for e in entries:
		SaveManager.mark_intro_seen(e["id"])
	closed.emit()
	queue_free()
