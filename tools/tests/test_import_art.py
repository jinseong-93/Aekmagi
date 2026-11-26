"""tools/import_art.py 단위 테스트. 가짜 그림(테스트용 도형)을 임시 폴더에 만들어 돌린다.
실행(저장소 루트): python3 -m unittest discover -s tools/tests -v
"""
import hashlib
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
import import_art  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent.parent


def ghost_on(bg, size=(600, 700), body=(255, 255, 255), line=(20, 20, 20)) -> Image.Image:
    """먹선으로 둘러싼 몸통(달걀귀신처럼 흰 몸통일 수도 있음)."""
    img = Image.new("RGB", size, bg)
    d = ImageDraw.Draw(img)
    d.ellipse((150, 120, 450, 640), fill=body, outline=line, width=10)
    d.ellipse((250, 300, 290, 340), fill=line)  # 눈
    return img


class ImportArtTest(unittest.TestCase):
    def setUp(self):
        self.tmp = Path(tempfile.mkdtemp())
        self.raw = self.tmp / "art_raw"
        self.game = self.tmp / "game"
        (self.raw / "chars").mkdir(parents=True)
        (self.raw / "bg").mkdir(parents=True)
        (self.game / "data").mkdir(parents=True)
        for f in ("art.json", "layout.json"):
            shutil.copy(ROOT / "game/data" / f, self.game / "data" / f)
        self.cfg = import_art.load_art_config(self.game)

    def tearDown(self):
        shutil.rmtree(self.tmp)

    def run_tool(self, *argv):
        return import_art.run(list(argv) + ["--no-sheet"], raw=self.raw, game=self.game, out_dir=self.tmp / "out")

    def out(self, name):
        return np.asarray(Image.open(self.game / "assets/chars" / f"{name}.png"))

    def test_ui_logo_green_removed_and_trimmed(self):
        """UI 그림(제목 로고): 초록 배경·떨어진 작은 조각(워터마크) 지우고 여백 자르기. 2026-11-08"""
        (self.raw / "ui").mkdir(parents=True)
        img = Image.new("RGB", (600, 200), (20, 240, 20))
        for x in range(150, 450):
            for y in range(60, 140):
                img.putpixel((x, y), (10, 10, 10))
        img.putpixel((580, 190), (200, 230, 200))   # 워터마크 흉내
        img.save(self.raw / "ui/test_logo.png")
        self.run_tool("test_logo")
        out = np.asarray(Image.open(self.game / "assets/ui/test_logo.png"))
        pad = import_art.TRIM_PAD_PX
        self.assertEqual(out.shape[1], 300 + pad * 2, "여백이 잘려 글자 폭(+옆 여유)만 남음 — 워터마크까지 안 늘어남")
        self.assertEqual(out.shape[0], 80 + pad, "위 여유만, 아래는 여백 없음")
        self.assertEqual(int((out[..., 3] > 10).sum()), 300 * 80, "초록·워터마크 없이 글자만")

    def test_ui_panel_mirror_quadrant_symmetric(self):
        """창 틀(mirror_quadrant): 바탕을 지우고 여백 없이 잘라 왼쪽 위 1/4을 네 귀퉁이로 → 완전 대칭, 오른쪽 아래 티끌 사라짐. 2026-11-10"""
        (self.raw / "ui").mkdir(parents=True)
        img = Image.new("RGB", (400, 400), (142, 124, 108))
        d = ImageDraw.Draw(img)
        d.rectangle((20, 20, 380, 380), fill=(250, 242, 234), outline=(40, 30, 25), width=6)
        d.ellipse((30, 30, 70, 70), fill=(200, 60, 50))          # 왼쪽 위 귀퉁이 장식
        d.rectangle((350, 350, 360, 360), fill=(255, 255, 255))  # 오른쪽 아래만 다른 것(워터마크 흉내)
        img.save(self.raw / "ui/test_panel.png")
        old = import_art.char_options
        import_art.char_options = lambda name: {"mirror_quadrant": True} if name == "test_panel" else {}
        try:
            self.run_tool("test_panel")
        finally:
            import_art.char_options = old
        out = np.asarray(Image.open(self.game / "assets/ui/test_panel.png")).astype(int)
        self.assertEqual(out.shape[0], out.shape[1])
        self.assertTrue(abs(out.shape[0] - 361) <= 2, f"바탕 없이 틀만(여백 없음): {out.shape}")
        self.assertTrue(np.array_equal(out, out[:, ::-1]), "좌우 대칭")
        self.assertTrue(np.array_equal(out, out[::-1, :]), "상하 대칭")

    def test_ui_button_mirror_lr_keeps_bottom_lip(self):
        """버튼(mirror_lr): 왼쪽 절반만 오른쪽에 뒤집어 붙여 좌우 대칭, 위아래는 그대로(아래 턱 유지). 2026-11-10"""
        (self.raw / "ui").mkdir(parents=True)
        img = Image.new("RGB", (600, 200), (228, 228, 227))
        d = ImageDraw.Draw(img)
        d.rectangle((50, 40, 550, 160), fill=(235, 185, 90), outline=(80, 40, 20), width=5)
        d.rectangle((55, 140, 545, 155), fill=(190, 130, 60))      # 아래 턱(위엔 없음)
        d.ellipse((60, 70, 100, 110), fill=(200, 60, 50))          # 왼쪽 구름
        img.save(self.raw / "ui/test_btn.png")
        old = import_art.char_options
        import_art.char_options = lambda name: {"mirror_lr": True} if name == "test_btn" else {}
        try:
            self.run_tool("test_btn")
        finally:
            import_art.char_options = old
        out = np.asarray(Image.open(self.game / "assets/ui/test_btn.png")).astype(int)
        self.assertTrue(np.array_equal(out, out[:, ::-1]), "좌우 대칭")
        self.assertFalse(np.array_equal(out, out[::-1, :]), "위아래는 뒤집지 않음(아래 턱 유지)")

    def test_ui_strip_keep_bg_mirror_tile(self):
        """띠(keep_bg + crop + mirror_tile_x): 바탕을 지우지 않고 워터마크 쪽을 잘라낸 뒤 좌우 거울로 이어 붙여 양 끝이 맞음. 2026-11-10"""
        (self.raw / "ui").mkdir(parents=True)
        img = Image.new("RGB", (400, 60), (70, 45, 35))
        d = ImageDraw.Draw(img)
        d.rectangle((0, 45, 399, 52), fill=(180, 60, 50))
        d.rectangle((10, 0, 30, 20), fill=(120, 80, 60))     # 왼쪽만 있는 결
        img.putpixel((390, 48), (255, 255, 255))            # 워터마크 흉내
        img.save(self.raw / "ui/test_strip.png")
        old = import_art.char_options
        import_art.char_options = lambda name: {"keep_bg": True, "crop": [0, 0, 380, 60], "mirror_tile_x": True} if name == "test_strip" else {}
        try:
            self.run_tool("test_strip")
        finally:
            import_art.char_options = old
        out = np.asarray(Image.open(self.game / "assets/ui/test_strip.png")).astype(int)
        self.assertEqual(out.shape[:2], (60, 760))
        self.assertTrue((out[..., 3] == 255).all(), "바탕 유지(투명 없음)")
        self.assertTrue(np.array_equal(out[:, 0], out[:, -1]), "양 끝이 같아 이음매 없음")
        self.assertFalse((out[..., :3] == 255).all(axis=2).any(), "워터마크 잘림")

    def test_ui_strip_mirror_tile_y(self):
        """세로 띠(돌담, mirror_tile_y): 위아래 거울로 이어 붙여 위·아래 끝이 맞음. 2026-11-10"""
        (self.raw / "ui").mkdir(parents=True)
        img = Image.new("RGB", (40, 100), (150, 145, 135))
        ImageDraw.Draw(img).rectangle((5, 0, 20, 10), fill=(60, 50, 40))
        img.save(self.raw / "ui/test_wall.png")
        old = import_art.char_options
        import_art.char_options = lambda name: {"keep_bg": True, "mirror_tile_y": True} if name == "test_wall" else {}
        try:
            self.run_tool("test_wall")
        finally:
            import_art.char_options = old
        out = np.asarray(Image.open(self.game / "assets/ui/test_wall.png")).astype(int)
        self.assertEqual(out.shape[:2], (200, 40))
        self.assertTrue(np.array_equal(out[0], out[-1]), "위·아래 끝이 같음")

    def test_soft_chroma_key_keeps_art_and_fades_shadow(self):
        # 판 배경 조각(입구): 순수 초록은 투명, 그림은 불투명, 초록으로 번진 어둠은 반투명 그림자로 남고 초록 기운이 빠진다
        img = Image.new("RGB", (30, 10), (0, 255, 0))
        for x in range(10):
            for y in range(10):
                img.putpixel((x, y), (120, 80, 50))            # 나무 문
                img.putpixel((x + 10, y), (40, 120, 40))       # 초록으로 번진 어둠
        out = np.asarray(import_art.soft_chroma_key(img, 20, 140))
        self.assertEqual(out[5, 25, 3], 0, "순수 초록은 투명")
        self.assertEqual(out[5, 5, 3], 255, "그림은 불투명")
        self.assertTrue(0 < out[5, 15, 3] < 255, "번진 어둠은 반투명")
        self.assertLessEqual(out[5, 15, 1], max(out[5, 15, 0], out[5, 15, 2]), "초록 기운이 빠짐")

    def test_fade_lines_only_dark_lines_below_band(self):
        # 바닥 줄눈만 흐리게: 위 띠(뒷담)는 그대로, 아래의 어두운 선은 주변 색 쪽으로, 돌 면은 그대로
        img = Image.new("RGB", (60, 60), (150, 160, 180))
        for y in range(60):
            img.putpixel((30, y), (40, 40, 50))   # 세로 먹선
        out = np.asarray(import_art.fade_lines(img, 0.5, 0.7, 10))
        self.assertEqual(tuple(out[10, 30]), (40, 40, 50), "위 띠는 그대로")
        self.assertGreater(int(out[45, 30, 0]), 90, "아래 먹선은 밝아짐")
        self.assertEqual(tuple(out[45, 10]), (150, 160, 180), "돌 면은 그대로")

    def test_char_flip_option(self):
        # flip: 좌우 뒤집기(방향이 반대로 그려진 캐릭터)
        img = Image.new("RGB", (200, 300), (255, 255, 255))
        d = ImageDraw.Draw(img)
        d.rectangle((40, 40, 160, 280), fill=(200, 60, 40), outline=(0, 0, 0), width=4)
        d.rectangle((40, 40, 80, 80), fill=(20, 20, 200))   # 왼쪽 위 표시
        with tempfile.TemporaryDirectory() as t:
            src = Path(t) / "x.png"
            img.save(src)
            args = import_art.argparse.Namespace(tolerance=48.0, soft=40.0, holes=False, rembg=False, dry_run=False)
            orig = import_art.char_options
            import_art.char_options = lambda name, path=None: {"flip": True}
            try:
                r = import_art.import_char(src, Path(t) / "out", import_art.load_art_config(), args)
            finally:
                import_art.char_options = orig
            out = np.asarray(Image.open(r.out_path))
            w = out.shape[1]
            self.assertGreater(int(out[30, w - 20, 2]), 150, "표시가 오른쪽 위로 옮김")
            self.assertIn("좌우 뒤집기", r.method)

    def test_icon_cropped_square_opaque(self):
        """앱 아이콘: 옵션의 crop(워터마크 피하기)으로 잘라 1024 정사각형·불투명(아이폰은 투명 아이콘 불가). 2026-11-08"""
        (self.raw / "icon").mkdir(parents=True)
        img = Image.new("RGB", (1024, 1024), (200, 120, 60))
        img.putpixel((950, 950), (255, 255, 255))   # 워터마크 자리 흉내
        img.save(self.raw / "icon/icon.png")
        self.run_tool("icon")
        out = Image.open(self.game / "icon.png")
        self.assertEqual(out.size, (1024, 1024))
        self.assertEqual(out.mode, "RGB")
        self.assertNotEqual(out.getpixel((1000, 1000)), (255, 255, 255), "crop으로 오른쪽 아래(워터마크)가 빠짐")

    def test_white_body_on_white_background_survives(self):
        ghost_on((255, 255, 255)).save(self.raw / "chars/egg_ghost.png")
        self.run_tool()
        a = self.out("egg_ghost")
        h, w, _ = a.shape
        self.assertEqual(h, self.cfg["char_height_px"])
        self.assertEqual(a[h // 2, w // 2, 3], 255, "먹선 안쪽 흰 몸통은 남아야 함")
        self.assertEqual(a[0, 0, 3], 0, "모서리는 투명")
        self.assertEqual(a[-1, 0, 3], 0)

    def test_green_screen_removed_without_green_fringe(self):
        ghost_on((0, 200, 0), body=(200, 60, 50)).save(self.raw / "chars/haetae.png")
        self.run_tool()
        a = self.out("haetae").astype(int)
        visible = a[..., 3] > 0
        greenish = (a[..., 1] > a[..., 0] + 30) & (a[..., 1] > a[..., 2] + 30) & visible
        self.assertEqual(int(greenish.sum()), 0, "남은 픽셀에 초록 번짐이 없어야 함")
        self.assertEqual(a[0, 0, 3], 0)

    def test_feet_at_bottom_and_trimmed(self):
        ghost_on((255, 255, 255)).save(self.raw / "chars/egg_ghost.png")
        self.run_tool()
        a = self.out("egg_ghost")[..., 3]
        self.assertTrue((a[-1] > 0).any(), "맨 아래 줄에 발끝이 닿아야 함(아래 여백 없음)")
        self.assertTrue((a[:, : import_art.TRIM_PAD_PX + 3] > 0).any() or (a[:, -import_art.TRIM_PAD_PX - 3:] > 0).any(),
                        "좌우 여백은 거의 없어야 함")

    def test_already_transparent_kept(self):
        img = Image.new("RGBA", (400, 500), (0, 0, 0, 0))
        ImageDraw.Draw(img).rectangle((100, 100, 300, 480), fill=(240, 240, 240, 255))
        img.save(self.raw / "chars/jangseung.png")
        reports = self.run_tool()
        self.assertEqual(reports[0].method, "이미 투명 배경")
        a = self.out("jangseung")
        self.assertEqual(a.shape[0], self.cfg["char_height_px"])
        self.assertEqual(a[a.shape[0] // 2, a.shape[1] // 2, 3], 255)

    def test_art_raw_untouched(self):
        ghost_on((255, 255, 255)).save(self.raw / "chars/egg_ghost.png")
        before = hashlib.sha256((self.raw / "chars/egg_ghost.png").read_bytes()).hexdigest()
        self.run_tool()
        after = hashlib.sha256((self.raw / "chars/egg_ghost.png").read_bytes()).hexdigest()
        self.assertEqual(before, after, "art_raw 원본은 바뀌면 안 됨")

    def test_warns_when_cut_at_edge(self):
        img = Image.new("RGB", (400, 400), (255, 255, 255))
        ImageDraw.Draw(img).rectangle((-20, 50, 300, 399), fill=(200, 50, 50), outline=(0, 0, 0), width=8)
        img.save(self.raw / "chars/cut.png")
        r = self.run_tool()[0]
        self.assertTrue(any("가장자리" in w for w in r.warnings), r.warnings)

    def test_warns_when_feet_cut_at_bottom(self):
        ghost_on((255, 255, 255), size=(900, 500), body=(90, 140, 200)).save(self.raw / "chars/wide.png")
        r = self.run_tool()[0]
        self.assertTrue(any("바닥" in w for w in r.warnings), r.warnings)

    def test_watermark_island_removed(self):
        """Gemini 워터마크(✦)처럼 본체와 떨어진 작은 조각은 지우고, 폭·발끝 기준은 본체로."""
        img = ghost_on((0, 255, 0), body=(220, 220, 235))
        ImageDraw.Draw(img).polygon([(560, 660), (566, 672), (578, 676), (566, 680), (560, 692), (554, 680), (542, 676), (554, 672)],
                                    fill=(150, 255, 150))
        img.save(self.raw / "chars/egg_ghost.png")
        r = self.run_tool()[0]
        self.assertTrue(any("조각" in w for w in r.warnings), r.warnings)
        clean = ghost_on((0, 255, 0), body=(220, 220, 235))
        clean.save(self.raw / "chars/clean.png")
        r2 = [x for x in self.run_tool() if x.name == "clean"][0]
        self.assertEqual(r.out_size, r2.out_size, "워터마크가 있어도 결과 크기는 깨끗한 그림과 같아야 함")

    def test_green_holes_inside_outline_removed(self):
        """초록 배경에서 선에 갇힌 초록 틈(리본 고리 등)도 지워야 함."""
        img = ghost_on((0, 255, 0), body=(220, 220, 235))
        d = ImageDraw.Draw(img)
        d.ellipse((420, 200, 520, 300), fill=(20, 20, 20))       # 검은 고리
        d.ellipse((440, 220, 500, 280), fill=(0, 255, 0))        # 고리 안 초록 틈
        img.save(self.raw / "chars/ribbon.png")
        self.run_tool()
        a = self.out("ribbon").astype(int)
        green = (a[..., 1] > a[..., 0] + 25) & (a[..., 1] > a[..., 2] + 25) & (a[..., 3] > 128)
        self.assertEqual(int(green.sum()), 0, "갇힌 초록 틈이 남음")

    def test_holes_keep_boxes_keep_pure_white_eyes(self):
        """holes_keep_boxes: 상자 안 흰 조각(순백 눈 흰자)은 남기고 밖의 흰 틈(체 그물 구멍)은 지운다. 2026-11-09 체"""
        img = Image.new("RGB", (600, 700), (253, 253, 253))
        d = ImageDraw.Draw(img)
        d.ellipse((100, 100, 500, 650), fill=(200, 150, 80), outline=(20, 20, 20), width=10)
        d.ellipse((180, 200, 260, 280), fill=(253, 253, 253), outline=(20, 20, 20), width=6)   # 그물 구멍(지움)
        d.ellipse((330, 450, 380, 490), fill=(253, 253, 253), outline=(20, 20, 20), width=6)   # 순백 눈(남김)
        r = import_art.Report("t")
        out = np.asarray(import_art.remove_solid_background(img, 48, 1.0, True, r, [[300, 420, 420, 520]]))
        self.assertLess(out[240, 220, 3], 20, "상자 밖 흰 틈은 지움")
        self.assertGreater(out[470, 355, 3], 200, "상자 안 흰 눈은 남김")

    def test_holes_remove_white_gap_but_keep_cream_eyes(self):
        """--holes는 배경과 같은 순백 틈만 지우고, 크림색 눈 흰자는 남긴다(2026-11-08 도깨비)."""
        img = Image.new("RGB", (600, 700), (253, 253, 253))
        d = ImageDraw.Draw(img)
        d.ellipse((100, 100, 500, 650), fill=(120, 70, 40), outline=(20, 20, 20), width=10)
        d.ellipse((180, 200, 260, 280), fill=(252, 243, 221), outline=(20, 20, 20), width=6)   # 크림색 눈
        d.ellipse((330, 420, 410, 500), fill=(253, 253, 253), outline=(20, 20, 20), width=6)   # 갇힌 순백 틈
        img.save(self.raw / "chars/gap.png")
        self.run_tool("--holes")
        a = self.out("gap")
        h, w = a.shape[:2]
        sx, sy = w / 400.0, h / 548.0  # 자른 뒤(대략 100~500, 100~650) 크기로 좌표 맞춤
        eye = a[int((240 - 102) * sy), int((220 - 98) * sx)]
        gap = a[int((460 - 102) * sy), int((370 - 98) * sx)]
        self.assertEqual(eye[3], 255, "크림색 눈은 남아야 함")
        self.assertEqual(gap[3], 0, "순백 틈은 지워져야 함")

    def test_dry_run_writes_nothing(self):
        ghost_on((255, 255, 255)).save(self.raw / "chars/egg_ghost.png")
        self.run_tool("--dry-run")
        self.assertFalse((self.game / "assets/chars/egg_ghost.png").exists())

    def test_background_resized_and_aspect_warning(self):
        Image.new("RGB", (2400, 1200), (120, 90, 70)).save(self.raw / "bg/yard.png")
        Image.new("RGB", (1000, 1000), (120, 90, 70)).save(self.raw / "bg/square.png")
        reports = {r.name: r for r in self.run_tool()}
        out = Image.open(self.game / "assets/bg/yard.png")
        self.assertEqual(out.height, self.cfg["bg_height_px"])
        self.assertFalse(reports["yard"].warnings)
        self.assertTrue(any("비율" in w for w in reports["square"].warnings))

    def test_contact_sheet_created(self):
        ghost_on((255, 255, 255)).save(self.raw / "chars/egg_ghost.png")
        (self.raw / "_anchor").mkdir()
        ghost_on((0, 200, 0), body=(200, 60, 50)).save(self.raw / "_anchor/haetae.png")
        import_art.run([], raw=self.raw, game=self.game, out_dir=self.tmp / "out")
        self.assertTrue((self.tmp / "out/contact_sheet.png").exists())


if __name__ == "__main__":
    unittest.main()
