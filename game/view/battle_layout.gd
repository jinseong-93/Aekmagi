class_name BattleLayout
extends RefCounted
## 칸 좌표 ↔ 화면 픽셀 변환. 수치는 data/layout.json에서만 온다.
## 긴 폰(expand)에서 늘어난 폭은 오른쪽(적 등장 구역·배경)으로 간다. 왼쪽 노치는 safe_left만큼 피한다.

var L: Dictionary
var rows: int
var cols: int
var cell: float
var safe_left: float
var viewport_size: Vector2


func _init(layout: Dictionary, grid_rows: int, grid_cols: int, vp_size: Vector2, safe_left_px: float) -> void:
	L = layout
	rows = grid_rows
	cols = grid_cols
	cell = float(L["cell_px"])
	viewport_size = vp_size
	safe_left = safe_left_px


func wall_rect() -> Rect2:
	return Rect2(safe_left, grid_top(), float(L["wall_px"]), rows * cell)


func grid_left() -> float:
	return safe_left + float(L["wall_px"])


## 줄 묶음은 화면 아래(여백 위)에 붙인다. 카드바와 첫 줄 사이에 남는 띠는 배경 풍경(뒷담·마을)이 보이는 자리.
## (2026-11-08 칸 168→150: 풍경이 수호물 뒤를 지나가지 않게 — 사용자: "벽쪽에 우리 캐릭터가 배치되는게 맘에안드는데")
func grid_top() -> float:
	return maxf(float(L["card_bar_px"]), viewport_size.y - float(L["bottom_margin_px"]) - rows * cell)


func grid_rect() -> Rect2:
	return Rect2(grid_left(), grid_top(), cols * cell, rows * cell)


## 칸 x(소수) → 화면 x
func x_to_px(x_cells: float) -> float:
	return grid_left() + x_cells * cell


func row_center_y(row: int) -> float:
	return grid_top() + (row + 0.5) * cell


## 캐릭터 발끝 y (칸 아래쪽 약간 위)
func row_feet_y(row: int) -> float:
	return grid_top() + (row + 1) * cell - (cell - float(L["unit_box_px"])) * 0.5


func cell_rect(row: int, col: int) -> Rect2:
	return Rect2(grid_left() + col * cell, grid_top() + row * cell, cell, cell)


## 화면 위치 → 칸. 그리드 밖이면 Vector2i(-1, -1).
func px_to_cell(pos: Vector2) -> Vector2i:
	if not grid_rect().has_point(pos):
		return Vector2i(-1, -1)
	return Vector2i(int((pos.y - grid_top()) / cell), int((pos.x - grid_left()) / cell))


func placeholder_color(id: String) -> Color:
	return Color.html(L["placeholder_colors"].get(id, "#888888"))
