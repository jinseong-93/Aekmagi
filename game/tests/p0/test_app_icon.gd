extends GutTest
## QA: app_icon_valid — 프로젝트 아이콘이 정해져 있고 1024×1024 정사각형·불투명(아이폰 아이콘은 투명하면 안 됨).
## 원본 art_raw/icon/icon.png → tools/import_art.py → game/icon.png (2026-11-08 A안 해태 얼굴).

func test_project_icon_square_opaque() -> void:
	var path: String = ProjectSettings.get_setting("application/config/icon", "")
	assert_eq(path, "res://icon.png", "프로젝트 아이콘 지정")
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	assert_not_null(img)
	assert_eq(img.get_width(), 1024)
	assert_eq(img.get_height(), 1024)
	assert_false(img.detect_alpha() != Image.ALPHA_NONE, "투명한 곳 없음")
