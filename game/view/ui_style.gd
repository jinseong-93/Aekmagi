class_name UiStyle
extends RefCounted
## 화면 공용 글꼴·색. 그레이박스용 임시 팔레트(M3에서 그림과 함께 다시 정한다).

const FONT_FILE: Font = preload("res://assets/ui/fonts/NotoSansKR-Subset.ttf")
const WEIGHT_REGULAR := 500
const WEIGHT_BOLD := 800

## 가변 글꼴이라 굵기를 정해 줘야 한다(기본값은 가늘게 나옴).
static var FONT: Font = _weighted(WEIGHT_BOLD)
static var FONT_REGULAR: Font = _weighted(WEIGHT_REGULAR)
## 큰 글자(제목·결과·배너·큰 버튼)용 붓 명조 "송명"(SIL OFL, 2026-11-10 사용자: "A로 진행해줘").
## 송명에 없는 글자는 고딕으로 대신(현재 게임 글자는 모두 있음 — 테스트가 확인).
const TITLE_FILE: Font = preload("res://assets/ui/fonts/SongMyung-Regular.ttf")
static var FONT_TITLE: Font = _title()


static func _title() -> Font:
	var f := FontVariation.new()
	f.base_font = TITLE_FILE
	f.fallbacks = [FONT_FILE]
	return f


## 글(여러 줄이면 가장 긴 줄)이 width 안에 들어가는 가장 큰 글자 크기: base_px부터 2씩 줄여 min_px까지.
## 영어처럼 한국어보다 긴 글이 칸·도장·버튼을 넘지 않게(2026-12-08 영어 지원). 한국어는 대개 base_px 그대로.
static func fit_px(text: String, font: Font, base_px: int, width: float, min_px: int = 16) -> int:
	var px := base_px
	while px > min_px and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 2
	return px


## 라벨 글자를 제 폭(label.size.x - pad)에 맞게 줄임.
static func fit_label(l: Label, pad: float = 0.0, min_px: int = 16) -> void:
	var px := l.get_theme_font_size("font_size")
	l.add_theme_font_size_override("font_size", fit_px(l.text, l.get_theme_font("font"), px, l.size.x - pad, min_px))


## 이 크기 이상은 제목 글꼴(layout.json title_font_min_px).
static func font_for(size: int) -> Font:
	return FONT_TITLE if size >= int(DataDB.layout.get("title_font_min_px", 999)) else FONT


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
const AMAKKI_TOOL := "@amakki"   # 액막이: 고른 줄의 잡귀를 한 번에(판마다 횟수 제한)


static func label(text: String, size: int, color: Color = TEXT, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_for(size))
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


## 한지 창 바탕(설정·결과·소개·도감 설명). 그림이 있으면 9칸 늘이기, 없으면 단색 상자(아트 규칙: 파일만 바꾸면 바뀜).
## 귀퉁이 칸 = 그림 크기 × layout.panel_skin.margin_frac. tile이면 변의 단청 무늬를 늘이지 않고 되풀이. 2026-11-10
static func paper_panel(fallback: Color) -> StyleBox:
	var sb := skin_box("panel_skin")
	return sb if sb else box(fallback, Color("#8a6a4a"), 5, 24)


## layout[key]의 그림으로 9칸 늘이기 상자(그림이 없으면 null). 귀퉁이 칸 = 그림의 짧은 변 × margin_frac.
static func skin_box(key: String) -> StyleBoxTexture:
	var skin: Dictionary = DataDB.layout.get(key, {})
	var path: String = skin.get("texture", "")
	if path == "" or not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path)
	var sb := StyleBoxTexture.new()
	sb.texture = tex
	if skin.has("margin_x_frac"):
		# 좌우로만 늘어나는 버튼: 양 끝(구름 무늬)만 고정, 위아래는 통째로 늘임
		var mx := roundf(tex.get_width() * float(skin["margin_x_frac"]))
		var my := roundf(tex.get_height() * float(skin["margin_y_frac"]))
		sb.texture_margin_left = mx
		sb.texture_margin_right = mx
		sb.texture_margin_top = my
		sb.texture_margin_bottom = my
	else:
		sb.set_texture_margin_all(roundf(float(mini(tex.get_width(), tex.get_height())) * float(skin["margin_frac"])))
	if skin.get("tile", false):
		sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
		sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE_FIT
	return sb


## 나무 틀(card_skin) 안쪽 두께: 틀 안 진한 바탕을 이만큼 들여서 깐다.
static func wood_inner_px(sb: StyleBoxTexture) -> float:
	return roundf(float(mini(sb.texture.get_width(), sb.texture.get_height())) * float(DataDB.layout["card_skin"]["inner_frac"]))


## 카드바의 작은 칸·버튼(부적 수·빨리 감기·메뉴)을 카드와 같은 나무 틀로. 2026-11-10 사용자: "남은 곳도 하나씩 맞춰줘" ①
## target이 Button이면 normal·hover·pressed(밝기만 바뀜)·disabled, Panel이면 panel에 틀 그림을 입히고,
## 틀 안 진한 바탕(Panel)을 맨 뒤 자식으로 깔아 돌려준다(색을 바꾸려면 set_wood_fill).
## 틀 그림이 없으면 아무것도 안 하고 null — 부르는 쪽의 단색 상자가 그대로 남는다(아트 규칙).
static func add_wood_frame(target: Control, fill: Color) -> Panel:
	var sb := skin_box("card_skin")
	if sb == null:
		return null
	var skin: Dictionary = DataDB.layout["card_skin"]
	if target is Button:
		target.add_theme_stylebox_override("normal", sb)
		for state in ["hover", "pressed"]:
			var s2: StyleBoxTexture = sb.duplicate()
			var k := float(skin[state + "_brightness"])
			s2.modulate_color = Color(k, k, k)
			target.add_theme_stylebox_override(state, s2)
		target.add_theme_stylebox_override("disabled", sb)
	else:
		target.add_theme_stylebox_override("panel", sb)
	var inner := wood_inner_px(sb)
	var p := Panel.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = Vector2(inner, inner)
	p.size = target.size - Vector2(inner, inner) * 2.0
	target.add_child(p)
	target.move_child(p, 0)
	set_wood_fill(p, fill)
	return p


static func set_wood_fill(fill_panel: Panel, fill: Color) -> void:
	fill_panel.add_theme_stylebox_override("panel", box(fill, Color(0, 0, 0, 0.5), 2, 4))


## 한지 창 안 글자·그림이 단청 띠에 닿지 않게 띄우는 안쪽 여백.
static func panel_pad() -> float:
	return float(DataDB.layout["panel_skin"]["content_pad_px"])


## 한국어는 띄어쓰기(어절) 단위로 줄을 바꾼다. Godot 자동 줄바꿈은 낱말 가운데("계/속")에서도 끊어서 직접 나눈다.
## 폭보다 긴 한 낱말은 그 줄에 혼자 둔다(넘침은 ui_text_no_overflow 테스트가 잡음).
## Label에는 autowrap_mode = AUTOWRAP_OFF 로 넣는다.
static func wrap_words(text: String, font: Font, font_size: int, width: float) -> String:
	var lines: PackedStringArray = []
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" ", false):
			var trial := word if line == "" else line + " " + word
			if line != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
				lines.append(line)
				line = word
			else:
				line = trial
		lines.append(line)
	return "\n".join(lines)


## 왼쪽 노치(안전 영역 밖) 폭을 화면 좌표로. 모바일에서만(PC는 0). 가로로 든 아이폰의 노치에 글자·버튼이 가리지 않게.
static func safe_left_px(vp: Vector2) -> float:
	if not OS.has_feature("mobile"):
		return 0.0
	var safe := DisplayServer.get_display_safe_area()
	var win := DisplayServer.window_get_size()
	if win.x <= 0:
		return 0.0
	return safe.position.x * vp.x / float(win.x)


## 캐릭터 작은 그림(그림이 없으면 색 네모 — 아트 규칙). 마당 고르기·결과 화면이 같이 씀.
static func char_icon(id: String, px: float) -> Control:
	var path := UnitView.CHAR_DIR.path_join(id + ".png")
	if ResourceLoader.exists(path):
		var tr := TextureRect.new()
		tr.texture = load(path)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size = Vector2(px, px)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return tr
	var box := ColorRect.new()
	box.color = Color.html(DataDB.layout["placeholder_colors"].get(id, "#888888"))
	box.size = Vector2(px, px)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box
