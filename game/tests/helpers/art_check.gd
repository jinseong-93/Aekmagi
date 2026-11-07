class_name ArtCheck
extends RefCounted
## 캐릭터 그림 검사(QA art_size_valid). 기준은 data/art.json — tools/import_art.py와 같은 파일.

const ALPHA_VISIBLE := 8.0 / 255.0


static func check_char(img: Image, cfg: Dictionary, name: String = "") -> PackedStringArray:
	var errors := PackedStringArray()
	if img == null or img.is_empty():
		errors.append("%s: 읽을 수 없음" % name)
		return errors
	if not img.detect_alpha():
		errors.append("%s: 투명 영역이 없음(배경이 안 지워짐)" % name)
		return errors
	var w := img.get_width()
	var h := img.get_height()
	for p in [Vector2i(0, 0), Vector2i(w - 1, 0)]:
		if img.get_pixelv(p).a >= ALPHA_VISIBLE:
			errors.append("%s: 위쪽 모서리 %s가 투명하지 않음" % [name, p])
	if h < int(cfg["char_min_height_px"]) or h > int(cfg["char_max_height_px"]):
		errors.append("%s: 높이 %d가 범위 %d~%d 밖" % [name, h, cfg["char_min_height_px"], cfg["char_max_height_px"]])
	if float(w) > h * float(cfg["char_max_width_ratio"]):
		errors.append("%s: 너무 넓음 %dx%d" % [name, w, h])
	var bottom_visible := false
	for x in w:
		if img.get_pixel(x, h - 1).a >= ALPHA_VISIBLE:
			bottom_visible = true
			break
	if not bottom_visible:
		errors.append("%s: 맨 아래 줄이 비어 있음(발끝이 바닥에 닿게 잘라야 함)" % name)
	return errors
