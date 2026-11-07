extends GutTest
## QA: art_size_valid — game/assets/chars의 모든 PNG가 투명 배경이고 정해진 크기 범위 안이다.

const CHAR_DIR := "res://assets/chars"


func _cfg() -> Dictionary:
	return DataLoader.load_json("res://data/art.json")


func test_art_size_valid() -> void:
	var cfg := _cfg()
	var count := 0
	for file in DirAccess.get_files_at(CHAR_DIR):
		if file.get_extension() != "png":
			continue
		count += 1
		# res:// 경로로 PNG를 직접 읽으면 엔진 경고가 나므로 실제 파일 경로로 읽는다(원본 파일 검사).
		var img := Image.load_from_file(ProjectSettings.globalize_path(CHAR_DIR.path_join(file)))
		var errors := ArtCheck.check_char(img, cfg, file)
		assert_eq(errors.size(), 0, "\n".join(errors))
	if count == 0:
		pass_test("아직 캐릭터 그림 없음(색 네모로 표시 중)")


# 검사기가 실제로 잘못된 그림을 잡는지(그림이 없어도 검사기는 검증).
func test_checker_rejects_bad_images() -> void:
	var cfg := _cfg()
	var h: int = cfg["char_height_px"]
	var good := Image.create(160, h, false, Image.FORMAT_RGBA8)
	good.fill_rect(Rect2i(30, 20, 100, h - 20), Color.RED)
	assert_eq(ArtCheck.check_char(good, cfg).size(), 0, "정상 그림 통과")

	var opaque := Image.create(160, h, false, Image.FORMAT_RGBA8)
	opaque.fill(Color.WHITE)
	assert_gt(ArtCheck.check_char(opaque, cfg).size(), 0, "배경이 안 지워진 그림")

	var tiny := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	tiny.fill_rect(Rect2i(5, 5, 30, 35), Color.RED)
	assert_gt(ArtCheck.check_char(tiny, cfg).size(), 0, "너무 작은 그림")

	var floating := Image.create(160, h, false, Image.FORMAT_RGBA8)
	floating.fill_rect(Rect2i(30, 20, 100, h - 60), Color.RED)
	assert_gt(ArtCheck.check_char(floating, cfg).size(), 0, "발끝 아래 여백")
