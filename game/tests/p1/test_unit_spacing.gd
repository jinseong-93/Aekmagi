extends GutTest
## QA: units_do_not_overlap — 잡귀가 수호물 앞에서 멈춰 물 때 그림이 크게 겹치지 않고(조금 닿는 건 괜찮음),
## 너무 멀리서 물지도 않는다. 커지는 잡귀(그슨대)는 줄 높이의 정해진 배수를 넘지 않는다.
## (2026-11-08 사용자: "겹치는 거 고쳐줘" — 멈추는 거리 0.55칸일 때 해태·달걀귀신이 50px 겹쳤음)

const MAX_OVERLAP_CELLS := 0.2   # 이만큼까지는 닿아 보여도 됨(무는 장면)
const MAX_GAP_CELLS := 0.3       # 이보다 떨어지면 허공을 무는 것처럼 보임


func _half_width_px(id: String, display: float, box: float) -> float:
	var tex: Texture2D = load(UnitView.CHAR_DIR.path_join(id + ".png"))
	return tex.get_width() * (box / tex.get_height()) * display * 0.5


func test_spirit_stops_touching_but_not_overlapping() -> void:
	var L: Dictionary = DataDB.layout
	var cell := float(L["cell_px"])
	var box := float(L["unit_box_px"])
	var contact_px := float(DataDB.balance["lane"]["spirit_contact_cells"]) * cell
	var disp: Dictionary = L["spirit_display_scale"]
	for gid in DataDB.guardians:
		var g_half := _half_width_px(gid, float(L["guardian_display_scale"].get(gid, 1.0)), box)
		for sid in DataDB.spirits:
			var s_half := _half_width_px(sid, float(disp.get(sid, 1.0)), box)
			var overlap := g_half + s_half - contact_px
			assert_lte(overlap, MAX_OVERLAP_CELLS * cell, "%s 앞의 %s가 %.0fpx 겹침" % [gid, sid, overlap])
			assert_gte(overlap, -MAX_GAP_CELLS * cell, "%s 앞의 %s가 %.0fpx 떨어져서 물음" % [gid, sid, -overlap])


func test_growing_spirit_stays_within_height_cap() -> void:
	var L: Dictionary = DataDB.layout
	var cell := float(L["cell_px"])
	var box := float(L["unit_box_px"])
	for sid in DataDB.spirits:
		var max_factor := 1.0
		for a in DataDB.spirits[sid].get("abilities", []):
			if a["type"] == "grow":
				max_factor = float(a["max_factor"])
		var display := float(L["spirit_display_scale"].get(sid, 1.0))
		var biggest := BattleView.spirit_visual_scale(display, max_factor, L, cell)
		assert_lte(box * biggest, float(L["spirit_max_height_cells"]) * cell + 0.5, "%s 최대 키가 줄 높이 제한 안" % sid)
		if max_factor > 1.0:
			assert_gt(biggest, BattleView.spirit_visual_scale(display, 1.0, L, cell), "%s 커지는 게 화면에도 보임" % sid)
