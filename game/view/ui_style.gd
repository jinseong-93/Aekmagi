class_name UiStyle
extends RefCounted
## 화면 공용 글꼴·색. 그레이박스용 임시 팔레트(M3에서 그림과 함께 다시 정한다).

const FONT_FILE: Font = preload("res://assets/ui/fonts/NotoSansKR-Subset.ttf")
const WEIGHT_REGULAR := 500
const WEIGHT_BOLD := 800

## 가변 글꼴이라 굵기를 정해 줘야 한다(기본값은 가늘게 나옴).
static var FONT: Font = _weighted(WEIGHT_BOLD)
static var FONT_REGULAR: Font = _weighted(WEIGHT_REGULAR)


static func _weighted(weight: int) -> Font:
	var f := FontVariation.new()
	f.base_font = FONT_FILE
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return f

const BAR_BG := Color(0.16, 0.10, 0.08, 0.92)
const BAR_LINE := Color("#c9a24a")
const TEXT := Color("#fff4dc")
const TEXT_DIM := Color(1, 1, 1, 0.45)
const GOLD := Color("#f3d66b")
const RED := Color("#b8322a")
const DANGER := Color("#ff4a3a")

## 카드바의 거두기 도구 id. 수호물 id와 겹치지 않게 @로 시작한다.
const REMOVE_TOOL := "@remove"


static func label(text: String, size: int, color: Color = TEXT, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", FONT)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if outline > 0:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func box(bg: Color, border: Color = Color.TRANSPARENT, border_w: int = 0, radius: int = 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	return sb
