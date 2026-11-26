#!/usr/bin/env python3
"""art_raw/ 의 그림을 게임용으로 정리해 game/assets/ 에 넣는다. (guides/art.md "가져오기 파이프라인")

  art_raw/chars/<id>.png  → 배경 제거 → 투명 여백 자르기 → 발끝(아래 가운데) 기준 → 높이 맞춤 → game/assets/chars/<id>.png
  art_raw/bg/<name>.png   → 높이 맞춤                                              → game/assets/bg/<name>.png
  art_raw/icon/icon.png   → (옵션의 crop으로 잘라) 1024×1024 정사각형, 불투명        → game/icon.png (앱 아이콘)
  art_raw/ui/<name>.png   → 배경 제거 → 작은 조각(워터마크) 제거 → 여백 자르기 → 옵션 height로 → game/assets/ui/<name>.png
  art_raw/_anchor/*.png   → 확인용 시트에 "기준 그림"으로만 나란히 놓는다(게임에는 안 들어감)

결과를 한 장에 모은 확인용 시트: tools/out/contact_sheet.png → 사람이 눈으로 확인.

원칙
- art_raw/ 는 읽기만 한다(수정·삭제하지 않음).
- 크기 기준은 game/data/art.json (게임 테스트 art_size_valid 와 같은 파일).
- 배경 제거 기본값은 "단색 배경 + 테두리에서 채우기": 그림 바깥 테두리에서 배경색과 비슷한 픽셀만 따라 들어가므로
  굵은 먹선에서 멈춘다 → 흰 배경에 흰 달걀귀신이어도 몸통은 남는다. 먹선이 끊긴 그림은 초록 배경(크로마키)으로 뽑는다.
- rembg 가 설치돼 있으면 --rembg 로 그쪽을 쓸 수 있다(라이선스는 CREDITS.md에 기록할 것).

사용법(저장소 루트에서)
  python3 tools/import_art.py              # 전부 가져오기 + 확인용 시트
  python3 tools/import_art.py haetae       # 이 id만
  python3 tools/import_art.py --tolerance 60 --holes
  python3 tools/import_art.py --dry-run    # 쓰지 않고 검사 결과만
필요: Pillow, numpy
"""
from __future__ import annotations

import argparse
import json
import sys
from dataclasses import dataclass, field
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "art_raw"
GAME = ROOT / "game"
OUT = Path(__file__).resolve().parent / "out"
FONT_PATH = GAME / "assets/ui/fonts/NotoSansKR-Subset.ttf"

ALPHA_VISIBLE = 8          # 이보다 투명한 픽셀은 "없음"으로 보고 잘라낸다
TRIM_PAD_PX = 2            # 자른 뒤 남길 투명 여백(가장자리 번짐 방지)
HOLE_COLOR_TOLERANCE = 12.0  # --holes: 갇힌 조각의 평균 색이 배경과 이만큼 가까워야 지움
ISLAND_MIN_RATIO = 0.02    # 가장 큰 조각의 2%보다 작은 떨어진 조각은 워터마크·티끌로 보고 지움
ISLAND_MAX_PARTS = 40      # 조각을 이만큼만 하나씩 세고, 나머지 아주 작은 티끌은 한꺼번에 지움


# ---------------------------------------------------------------------------
# 설정
# ---------------------------------------------------------------------------

def load_art_config(game_dir: Path = GAME) -> dict:
    with open(game_dir / "data/art.json", encoding="utf-8") as f:
        return json.load(f)


# ---------------------------------------------------------------------------
# 배경 제거
# ---------------------------------------------------------------------------

def border_pixels(rgb: np.ndarray, ring: int = 3) -> np.ndarray:
    h, w, _ = rgb.shape
    parts = [rgb[:ring].reshape(-1, 3), rgb[-ring:].reshape(-1, 3),
             rgb[:, :ring].reshape(-1, 3), rgb[:, -ring:].reshape(-1, 3)]
    return np.concatenate(parts).astype(np.float32)


def flood_from_border(candidate: np.ndarray) -> np.ndarray:
    """candidate(배경색과 비슷한 픽셀) 중 그림 테두리와 이어진 것만 True. 4방향 연결."""
    h, w = candidate.shape
    region = np.zeros_like(candidate)
    seed = np.zeros_like(candidate)
    seed[0, :] = seed[-1, :] = True
    seed[:, 0] = seed[:, -1] = True
    frontier = seed & candidate
    region |= frontier
    while frontier.any():
        grow = np.zeros_like(candidate)
        grow[1:, :] |= frontier[:-1, :]
        grow[:-1, :] |= frontier[1:, :]
        grow[:, 1:] |= frontier[:, :-1]
        grow[:, :-1] |= frontier[:, 1:]
        frontier = grow & candidate & ~region
        region |= frontier
    return region


def dilate(mask: np.ndarray, steps: int = 1) -> np.ndarray:
    out = mask.copy()
    for _ in range(steps):
        grow = out.copy()
        grow[1:, :] |= out[:-1, :]
        grow[:-1, :] |= out[1:, :]
        grow[:, 1:] |= out[:, :-1]
        grow[:, :-1] |= out[:, 1:]
        out = grow
    return out


@dataclass
class Report:
    name: str
    src_size: tuple[int, int] = (0, 0)
    out_size: tuple[int, int] = (0, 0)
    method: str = ""
    warnings: list[str] = field(default_factory=list)
    out_path: Path | None = None


def remove_solid_background(img: Image.Image, tolerance: float, soft: float, holes: bool, report: Report,
                            holes_keep_boxes: list | None = None) -> Image.Image:
    rgba = np.asarray(img.convert("RGBA")).astype(np.float32)
    rgb = rgba[..., :3]
    border = border_pixels(rgb)
    bg = np.median(border, axis=0)
    spread = float(np.percentile(np.linalg.norm(border - bg, axis=1), 90))
    if spread > tolerance:
        report.warnings.append(f"테두리 색이 고르지 않음(편차 {spread:.0f}) — 단색 배경이 아니면 배경이 남을 수 있음")

    dist = np.linalg.norm(rgb - bg, axis=2)
    candidate = dist < tolerance
    background = flood_from_border(candidate)

    enclosed = candidate & ~background
    enclosed_ratio = enclosed.mean()
    is_chroma_green = bg[1] > bg[0] + 40 and bg[1] > bg[2] + 40
    if is_chroma_green:
        # 초록 배경은 "캐릭터에 초록 없음"이 규칙이라, 선에 갇힌 초록 틈(리본 고리·팔 사이)도 배경이다.
        background |= enclosed
    elif holes:
        # 선에 갇힌 영역 중 "평균 색이 배경과 거의 같은" 조각만 배경(팔·곤봉 사이 틈).
        # 크림색 눈 흰자·뿔처럼 배경과 조금이라도 다른 색은 남긴다(2026-11-08 도깨비에서 확인).
        rem = enclosed.copy()
        while rem.any():
            ys, xs = np.nonzero(rem)
            part = flood_from_seed(rem, ys[0], xs[0])
            rem &= ~part
            # holes_keep_boxes: 원본 좌표 [x0, y0, x1, y1] 안에 가운데가 있는 조각은 남김 — 배경과 같은 흰색 눈 흰자 등.
            # (2026-11-09 체: 그물 구멍은 지우고 얼굴의 눈은 남김. 크기로는 못 가름 — 그물 가장자리 조각이 눈보다 작음)
            pys, pxs = np.nonzero(part)
            cy, cx = float(pys.mean()), float(pxs.mean())
            keep = any(b[0] <= cx <= b[2] and b[1] <= cy <= b[3] for b in (holes_keep_boxes or []))
            if not keep and np.linalg.norm(rgb[part].mean(axis=0) - bg) < HOLE_COLOR_TOLERANCE:
                background |= part
    elif enclosed_ratio > 0.005:
        report.warnings.append(f"먹선 안쪽에 배경색 영역 {enclosed_ratio:.1%} — 팔·다리 틈이면 --holes, 흰 몸통이면 무시")

    # 가장자리: 배경 옆 1~2px은 배경과의 거리로 부드러운 알파
    edge = dilate(background, 2) & ~background
    alpha = np.where(background, 0.0, 1.0)
    edge_alpha = np.clip((dist - tolerance) / soft, 0.0, 1.0)
    alpha = np.where(edge, np.minimum(alpha, np.maximum(edge_alpha, 0.0)), alpha)
    alpha = np.minimum(alpha, rgba[..., 3] / 255.0)

    # 반투명 가장자리에 섞인 배경색 빼기(흰 테두리·초록 번짐 방지)
    a = np.maximum(alpha, 1e-3)[..., None]
    unmixed = (rgb - bg * (1.0 - a)) / a
    rgb = np.where((edge & (alpha > 0) & (alpha < 1))[..., None], np.clip(unmixed, 0, 255), rgb)
    if is_chroma_green:
        # 초록 배경이면 그림 전체에서 초록 기운을 뺀다(디스필). "캐릭터에 초록 없음"이 규칙이라 안전하다.
        # 선·흰 옷과 초록이 섞인 중간색 픽셀(허용 범위 밖이라 배경으로 안 잡힌 것)까지 처리된다.
        g_cap = np.maximum(rgb[..., 0], rgb[..., 2])
        rgb[..., 1] = np.minimum(rgb[..., 1], g_cap)

    out = np.dstack([rgb, alpha * 255.0]).round().clip(0, 255).astype(np.uint8)
    report.method = f"단색 배경 제거(배경 {tuple(int(c) for c in bg)}, 허용 {tolerance:.0f})"
    return Image.fromarray(out, "RGBA")


def has_transparent_background(img: Image.Image) -> bool:
    if img.mode not in ("RGBA", "LA", "PA"):
        return False
    a = np.asarray(img.convert("RGBA"))[..., 3]
    corners = [a[0, 0], a[0, -1], a[-1, 0], a[-1, -1]]
    return max(corners) < ALPHA_VISIBLE and (a < ALPHA_VISIBLE).mean() > 0.05


def remove_with_rembg(img: Image.Image, report: Report) -> Image.Image:
    from rembg import remove  # 선택 의존성
    report.method = "rembg"
    return remove(img.convert("RGBA"))


def flood_from_seed(mask: np.ndarray, y: int, x: int) -> np.ndarray:
    """mask 안에서 (y, x)와 이어진 영역(4방향)."""
    region = np.zeros_like(mask)
    frontier = np.zeros_like(mask)
    frontier[y, x] = True
    region |= frontier
    while frontier.any():
        grow = np.zeros_like(mask)
        grow[1:, :] |= frontier[:-1, :]
        grow[:-1, :] |= frontier[1:, :]
        grow[:, 1:] |= frontier[:, :-1]
        grow[:, :-1] |= frontier[:, 1:]
        frontier = grow & mask & ~region
        region |= frontier
    return region


def remove_small_islands(img: Image.Image, report: Report, min_ratio: float = ISLAND_MIN_RATIO) -> Image.Image:
    """본체와 떨어진 작은 조각(워터마크 ✦, 티끌)을 지운다. 가장 큰 조각의 min_ratio보다 작은 것만."""
    arr = np.array(img)
    visible = arr[..., 3] >= ALPHA_VISIBLE
    remaining = visible.copy()
    parts: list[np.ndarray] = []
    for _ in range(ISLAND_MAX_PARTS):
        ys, xs = np.nonzero(remaining)
        if len(ys) == 0:
            break
        part = flood_from_seed(remaining, ys[0], xs[0])
        parts.append(part)
        remaining &= ~part
    if len(parts) <= 1:
        return img
    biggest = max(p.sum() for p in parts)
    removed = [p for p in parts if p.sum() < biggest * min_ratio]
    if remaining.any():  # 조각이 너무 많으면 나머지(아주 작은 티끌들)도 지운다
        removed.append(remaining)
    if not removed:
        return img
    kill = np.zeros_like(visible)
    for p in removed:
        kill |= p
    # 조각 가장자리의 반투명 픽셀까지 지우도록 1px 넓힌다(본체와는 떨어져 있으므로 안전)
    kill = dilate(kill, 1) & ~dilate(visible & ~kill, 0)
    arr[..., 3] = np.where(kill, 0, arr[..., 3])
    report.warnings.append(f"본체와 떨어진 작은 조각 {len(removed)}개 지움(워터마크·티끌) — 확인용 시트로 확인")
    return Image.fromarray(arr, "RGBA")


# ---------------------------------------------------------------------------
# 자르기·크기
# ---------------------------------------------------------------------------

def trim(img: Image.Image, report: Report) -> Image.Image:
    a = np.asarray(img)[..., 3]
    ys, xs = np.nonzero(a >= ALPHA_VISIBLE)
    if len(ys) == 0:
        raise ValueError("남은 그림이 없음 — 배경 제거가 그림까지 지웠거나 빈 이미지")
    h, w = a.shape
    if ys.min() == 0 or xs.min() == 0 or xs.max() == w - 1:
        report.warnings.append("그림이 원본 가장자리에 닿음 — 머리·옆이 잘린 그림일 수 있음")
    if ys.max() == h - 1:
        report.warnings.append("그림이 원본 바닥에 닿음 — 발이 잘린 그림일 수 있음(전신으로 다시 뽑기)")
    box = (max(xs.min() - TRIM_PAD_PX, 0), max(ys.min() - TRIM_PAD_PX, 0), min(xs.max() + 1 + TRIM_PAD_PX, w), ys.max() + 1)
    return img.crop(box)  # 아래쪽은 여백 없이: 발끝 = 이미지 바닥


def resize_to_height(img: Image.Image, height: int) -> Image.Image:
    w, h = img.size
    new_w = max(1, round(w * height / h))
    # 알파를 곱한 상태로 줄여야 가장자리에 어두운 테두리가 안 생긴다
    return img.convert("RGBa").resize((new_w, height), Image.LANCZOS).convert("RGBA")


# ---------------------------------------------------------------------------
# 가져오기
# ---------------------------------------------------------------------------

OPTIONS_PATH = Path(__file__).resolve().parent / "import_options.json"


def char_options(name: str, path: Path = OPTIONS_PATH) -> dict:
    """캐릭터별로 기억해 둘 가져오기 옵션(예: {"dokkaebi": {"holes": true}})."""
    if not path.exists():
        return {}
    with open(path, encoding="utf-8") as f:
        return json.load(f).get(name, {})


def import_char(src: Path, dst_dir: Path, cfg: dict, args) -> Report:
    report = Report(src.stem)
    opts = char_options(src.stem)
    img = Image.open(src)
    img.load()
    report.src_size = img.size
    if has_transparent_background(img):
        report.method = "이미 투명 배경"
        cut = img.convert("RGBA")
    elif args.rembg:
        cut = remove_with_rembg(img, report)
    else:
        cut = remove_solid_background(img, args.tolerance, args.soft, args.holes or opts.get("holes", False), report,
                                opts.get("holes_keep_boxes"))
    cut = remove_small_islands(cut, report)
    cut = trim(cut, report)
    if opts.get("flip"):
        # 방향이 반대로 그려진 그림(수호물은 오른쪽, 잡귀는 왼쪽을 봐야 함) — 좌우 뒤집기. 2026-11-26 방상시
        cut = cut.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        report.method += " + 좌우 뒤집기"
    target_h = int(cfg["char_height_px"])
    if cut.height < target_h:
        report.warnings.append(f"원본 그림 높이 {cut.height}px < 목표 {target_h}px — 늘려서 흐려짐. 더 큰 원본 권장")
    out = resize_to_height(cut, target_h)
    report.out_size = out.size
    if out.width > out.height * float(cfg["char_max_width_ratio"]):
        report.warnings.append(f"너무 넓음({out.width}x{out.height}) — 한 칸에 안 들어갈 수 있음")
    coverage = (np.asarray(out)[..., 3] >= ALPHA_VISIBLE).mean()
    if coverage > 0.92:
        report.warnings.append(f"투명한 곳이 거의 없음(그림 {coverage:.0%}) — 배경이 안 지워졌을 수 있음")
    if not args.dry_run:
        dst_dir.mkdir(parents=True, exist_ok=True)
        report.out_path = dst_dir / f"{src.stem}.png"
        out.save(report.out_path, optimize=True)
    report._image = out  # 확인용 시트에서 사용
    return report


def soft_chroma_key(img: Image.Image, lo: float, hi: float) -> Image.Image:
    """초록 배경을 "초록이 얼마나 짙은가"로 부드럽게 지운다: 초록 기운(G - max(R, B))이 lo 이하면 불투명, hi 이상이면 투명.
    그 사이(문 사이 어둠이 초록으로 번진 곳)는 반투명 그림자로 남고, 초록 기운은 뺀다(디스필). 판 배경 조각용(2026-11-25 입구)."""
    rgb = np.asarray(img.convert("RGB")).astype(np.float32)
    g_cap = np.maximum(rgb[..., 0], rgb[..., 2])
    excess = np.clip(rgb[..., 1] - g_cap, 0.0, 255.0)
    alpha = np.clip(1.0 - (excess - lo) / (hi - lo), 0.0, 1.0)
    rgb[..., 1] = np.minimum(rgb[..., 1], g_cap)
    out = np.dstack([rgb, alpha * 255.0]).round().clip(0, 255).astype(np.uint8)
    return Image.fromarray(out, "RGBA")


def fade_lines(img: Image.Image, from_frac: float, mix: float, thr: float, median: int = 9) -> Image.Image:
    """바닥 그림의 먹선(돌 줄눈)만 흐리게: 그림 위 from_frac 아래에서, 주변(중앙값)보다 어두운 선 픽셀을 주변 색 쪽으로 mix만큼 당긴다.
    돌 면·밝은 결은 그대로라 번지거나 뿌옇지 않다(통째로 흐리게 하면 안개 낀 것처럼 보였음). 2026-11-26 마당 3 박석:
    사용자 "박석 줄눈이 마당 1·2 바닥보다 뚜렷합니다 이부분 보완해줘"."""
    from PIL import ImageFilter
    y0 = int(img.height * from_frac)
    part = img.crop((0, y0, img.width, img.height)).convert("RGB")
    p = np.asarray(part).astype(np.float32)
    m = np.asarray(part.filter(ImageFilter.MedianFilter(median))).astype(np.float32)
    dark = np.clip((m.mean(axis=2) - p.mean(axis=2) - 2.0) / thr, 0.0, 1.0)[..., None]
    out = img.convert("RGB").copy()
    out.paste(Image.fromarray((p + (m - p) * dark * mix).round().clip(0, 255).astype(np.uint8)), (0, y0))
    return out


def import_bg(src: Path, dst_dir: Path, cfg: dict, args) -> Report:
    report = Report(src.stem)
    opts = char_options(src.stem)
    img = Image.open(src).convert("RGB")
    report.src_size = img.size
    report.method = "배경(크기만 맞춤)"
    if opts.get("fade_lines"):
        fl = opts["fade_lines"]
        img = fade_lines(img, float(fl["from_frac"]), float(fl["mix"]), float(fl["thr"]))
        report.method += " + 바닥 줄눈 흐리게"
    if opts.get("soft_key"):
        # 판 배경 조각(입구 등): 초록 배경을 지운 세로 그림 — 넓은 배경이 아니라서 비율 검사는 하지 않음
        img = soft_chroma_key(img, float(opts["soft_key"][0]), float(opts["soft_key"][1]))
        report.method += " + 초록 배경 부드럽게 지우기"
    elif img.width / img.height < float(cfg["bg_min_aspect"]):
        report.warnings.append(f"가로세로 비율 {img.width / img.height:.2f} < {cfg['bg_min_aspect']} — 긴 폰에서 빈 곳이 생김")
    h = int(opts.get("height", cfg["bg_height_px"]))
    if img.height < h:
        report.warnings.append(f"원본 높이 {img.height}px < {h}px — 늘려서 흐려짐")
    out = img.resize((round(img.width * h / img.height), h), Image.LANCZOS)
    report.out_size = out.size
    if not args.dry_run:
        dst_dir.mkdir(parents=True, exist_ok=True)
        report.out_path = dst_dir / f"{src.stem}.png"
        out.save(report.out_path, optimize=True)
    report._image = out
    return report


ICON_PX = 1024


def import_ui(src: Path, dst_dir: Path, args) -> Report:
    """UI 그림(제목 로고 등): 단색 배경 제거 + 작은 조각 제거 + 여백 자르기 + 옵션의 height로 맞춤."""
    report = Report(src.stem)
    opts = char_options(src.stem)
    img = Image.open(src)
    img.load()
    report.src_size = img.size
    if opts.get("keep_bg"):
        # 화면 끝까지 꽉 찬 띠(카드바 나무): 바탕을 지우지 않고 crop(워터마크 피하기)만 → 좌우 거울 이어 붙이기
        cut = img.convert("RGBA")
        report.method = "바탕 유지"
        if opts.get("crop"):
            cut = cut.crop(tuple(opts["crop"]))
        if opts.get("mirror_tile_x"):
            cut = mirror_tile_x(cut, report)
        if opts.get("mirror_tile_y"):
            cut = mirror_tile_y(cut, report)
        h = int(opts.get("height", cut.height))
        out = resize_to_height(cut, h)
        report.out_size = out.size
        if not args.dry_run:
            dst_dir.mkdir(parents=True, exist_ok=True)
            report.out_path = dst_dir / f"{src.stem}.png"
            out.save(report.out_path, optimize=True)
        return report
    cut = img.convert("RGBA") if has_transparent_background(img) else \
        remove_solid_background(img, args.tolerance, args.soft, args.holes or opts.get("holes", False), report,
                                opts.get("holes_keep_boxes"))
    cut = remove_small_islands(cut, report)
    if opts.get("mirror_quadrant"):
        cut = mirror_quadrant(cut, report)
    elif opts.get("mirror_lr"):
        cut = mirror_lr(cut, report)
    else:
        cut = trim(cut, report)
    h = int(opts.get("height", cut.height))
    if cut.height < h:
        report.warnings.append(f"원본 높이 {cut.height}px < {h}px — 늘려서 흐려짐")
    out = resize_to_height(cut, h)
    report.out_size = out.size
    if not args.dry_run:
        dst_dir.mkdir(parents=True, exist_ok=True)
        report.out_path = dst_dir / f"{src.stem}.png"
        out.save(report.out_path, optimize=True)
    return report


def mirror_quadrant(img: Image.Image, report: Report) -> Image.Image:
    """9칸 늘이기용 창 틀: 여백 없이 딱 잘라 왼쪽 위 1/4을 좌우·상하로 뒤집어 붙임 → 네 귀퉁이가 똑같고 완전 대칭.
    (Gemini가 귀퉁이를 조금씩 다르게 그리거나 한 귀퉁이에 워터마크가 붙어도 왼쪽 위 하나만 쓰므로 사라짐.) 2026-11-10"""
    box = img.getchannel("A").point(lambda a: 255 if a > ALPHA_VISIBLE else 0).getbbox()
    if box:
        img = img.crop(box)
    hw, hh = img.width // 2, img.height // 2   # 직사각형(카드 틀)도 됨
    q = img.crop((0, 0, hw, hh))
    out = Image.new("RGBA", (hw * 2, hh * 2))
    out.paste(q, (0, 0))
    out.paste(q.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (hw, 0))
    out.paste(q.transpose(Image.Transpose.FLIP_TOP_BOTTOM), (0, hh))
    out.paste(q.transpose(Image.Transpose.ROTATE_180), (hw, hh))
    report.method += " + 왼쪽 위 1/4 대칭 복사"
    return out


def mirror_lr(img: Image.Image, report: Report) -> Image.Image:
    """좌우로만 늘어나는 버튼: 여백 없이 잘라 왼쪽 절반을 오른쪽에 뒤집어 붙임(아래 그림자 턱은 그대로). 2026-11-10"""
    box = img.getchannel("A").point(lambda a: 255 if a > ALPHA_VISIBLE else 0).getbbox()
    if box:
        img = img.crop(box)
    hw = img.width // 2
    left = img.crop((0, 0, hw, img.height))
    out = Image.new("RGBA", (hw * 2, img.height))
    out.paste(left, (0, 0))
    out.paste(left.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (hw, 0))
    report.method += " + 왼쪽 절반 좌우 대칭 복사"
    return out


def mirror_tile_x(img: Image.Image, report: Report) -> Image.Image:
    """옆으로 되풀이할 띠: [그림 | 좌우 뒤집은 그림]으로 이어 붙여 양 끝이 반드시 맞게(이음매 없음). 2026-11-10"""
    out = Image.new("RGBA", (img.width * 2, img.height))
    out.paste(img, (0, 0))
    out.paste(img.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (img.width, 0))
    report.method += " + 좌우 거울 이어 붙이기"
    return out


def mirror_tile_y(img: Image.Image, report: Report) -> Image.Image:
    """위아래로 되풀이할 띠(돌담): [그림 / 위아래 뒤집은 그림]으로 이어 붙여 위·아래 끝이 반드시 맞게. 2026-11-10"""
    out = Image.new("RGBA", (img.width, img.height * 2))
    out.paste(img, (0, 0))
    out.paste(img.transpose(Image.Transpose.FLIP_TOP_BOTTOM), (0, img.height))
    report.method += " + 위아래 거울 이어 붙이기"
    return out


def import_icon(src: Path, dst: Path, args) -> Report:
    """앱 아이콘: 옵션의 crop(워터마크 피하기 등)으로 잘라 정사각형 1024로. 아이폰 아이콘은 투명하면 안 되므로 RGB로."""
    report = Report("icon")
    img = Image.open(src).convert("RGB")
    report.src_size = img.size
    crop = char_options("icon").get("crop")
    if crop:
        img = img.crop(tuple(crop))
        report.method = f"잘라냄 {crop}"
    else:
        report.method = "그대로"
    if img.width != img.height:
        report.warnings.append(f"정사각형이 아님({img.width}x{img.height}) — 가운데로 잘라 맞춤")
        side = min(img.size)
        left, top = (img.width - side) // 2, (img.height - side) // 2
        img = img.crop((left, top, left + side, top + side))
    if img.width < ICON_PX:
        report.warnings.append(f"{img.width}px → {ICON_PX}px로 늘림(조금 흐려질 수 있음). 더 큰 원본 권장")
    out = img.resize((ICON_PX, ICON_PX), Image.LANCZOS)
    report.out_size = out.size
    if not args.dry_run:
        out.save(dst, optimize=True)
        report.out_path = dst
    return report


# ---------------------------------------------------------------------------
# 확인용 시트
# ---------------------------------------------------------------------------

def _font(size: int):
    try:
        return ImageFont.truetype(str(FONT_PATH), size)
    except OSError:
        return ImageFont.load_default()


def checker(size: tuple[int, int], cell: int = 16) -> Image.Image:
    w, h = size
    yy, xx = np.mgrid[0:h, 0:w]
    on = ((yy // cell + xx // cell) % 2).astype(bool)
    arr = np.where(on[..., None], np.array([205, 205, 205]), np.array([245, 245, 245])).astype(np.uint8)
    return Image.fromarray(arr, "RGB")


def contact_sheet(chars: list[tuple[str, Image.Image, list[str]]], anchor: Image.Image | None, cfg: dict,
                  layout: dict, out_path: Path) -> Path:
    """칸마다: 왼쪽 = 결과 원본(체크무늬 위, 투명 확인) / 오른쪽 = 게임 크기 미리보기(칸 위, 발끝 선).
    맨 아래 줄: 모두 게임 크기로 나란히(크기·그림체 비교). 기준 그림이 있으면 맨 앞."""
    cell = int(layout["cell_px"])
    disp = int(layout["unit_box_px"])
    full_h = int(cfg["char_height_px"])
    entries = ([("기준: haetae", anchor, [])] if anchor is not None else []) + chars
    tile_w, tile_h = 2 * full_h + 60, full_h + 90
    cols = 3
    rows = (len(entries) + cols - 1) // cols
    lineup_h = cell + 80
    sheet = Image.new("RGB", (cols * tile_w + 40, rows * tile_h + lineup_h + 80), (40, 32, 30))
    draw = ImageDraw.Draw(sheet)
    title_f, name_f, warn_f = _font(30), _font(22), _font(18)
    draw.text((20, 18), "확인용 시트 — 왼쪽: 투명 확인 / 오른쪽: 게임 크기(칸 168, 표시 140)", fill=(255, 244, 220), font=title_f)

    def fit(img: Image.Image, h: int) -> Image.Image:
        return img.convert("RGBa").resize((max(1, round(img.width * h / img.height)), h), Image.LANCZOS).convert("RGBA")

    for i, (name, img, warns) in enumerate(entries):
        x0 = 20 + (i % cols) * tile_w
        y0 = 70 + (i // cols) * tile_h
        big = fit(img, full_h)
        if big.width > full_h:
            big = big.resize((full_h, round(big.height * full_h / big.width)), Image.LANCZOS)
        bg = checker((full_h, full_h))
        bg.paste(big, ((full_h - big.width) // 2, full_h - big.height), big)
        sheet.paste(bg, (x0, y0))
        # 게임 미리보기: 노을빛 마당 + 반투명 돌길 칸 + 발끝 선
        prev = Image.new("RGB", (cell, full_h), (170, 110, 85))
        pd = ImageDraw.Draw(prev, "RGBA")
        top = full_h - cell
        pd.rounded_rectangle((7, top + 7, cell - 8, full_h - 8), radius=16, fill=(255, 238, 205, 40), outline=(255, 240, 220, 60), width=2)
        small = fit(img, disp)
        feet_y = full_h - (cell - disp) // 2
        prev.paste(small, ((cell - small.width) // 2, feet_y - small.height), small)
        pd.line((0, feet_y, cell, feet_y), fill=(255, 80, 60, 160), width=1)
        sheet.paste(prev, (x0 + full_h + 16, y0))
        draw.text((x0, y0 + full_h + 6), f"{name}  {img.width}x{img.height}", fill=(255, 244, 220), font=name_f)
        for k, w in enumerate(warns[:2]):
            draw.text((x0, y0 + full_h + 36 + k * 22), "! " + w.split(" — ")[0], fill=(255, 170, 120), font=warn_f)

    # 나란히 보기
    ly = 70 + rows * tile_h + 10
    draw.text((20, ly), "게임 크기로 나란히", fill=(255, 244, 220), font=name_f)
    strip = Image.new("RGB", (sheet.width - 40, cell), (150, 100, 85))
    sd = ImageDraw.Draw(strip, "RGBA")
    x = 10
    for name, img, _ in entries:
        sd.rounded_rectangle((x + 7, 7, x + cell - 8, cell - 8), radius=16, fill=(255, 238, 205, 40))
        small = fit(img, disp)
        if small.width > cell * 1.6:
            small = small.resize((int(cell * 1.6), round(small.height * cell * 1.6 / small.width)), Image.LANCZOS)
        strip.paste(small, (x + (cell - small.width) // 2, cell - (cell - disp) // 2 - small.height), small)
        x += cell
        if x > strip.width - cell:
            break
    sheet.paste(strip, (20, ly + 36))
    out_path.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out_path)
    return out_path


# ---------------------------------------------------------------------------
# 실행
# ---------------------------------------------------------------------------

def run(argv: list[str] | None = None, raw: Path = RAW, game: Path = GAME, out_dir: Path = OUT) -> list[Report]:
    p = argparse.ArgumentParser(description="art_raw → game/assets 그림 가져오기")
    p.add_argument("ids", nargs="*", help="이 이름만 가져오기 (예: haetae egg_ghost)")
    p.add_argument("--tolerance", type=float, default=48.0, help="배경색과 이만큼 가까우면 배경 (기본 48)")
    p.add_argument("--soft", type=float, default=40.0, help="가장자리 부드럽게 하는 폭 (기본 40)")
    p.add_argument("--holes", action="store_true", help="먹선 안쪽에 갇힌 배경색 영역도 지우기 (팔·다리 사이 틈)")
    p.add_argument("--rembg", action="store_true", help="rembg로 배경 제거 (설치 필요)")
    p.add_argument("--dry-run", action="store_true", help="파일을 쓰지 않고 검사만")
    p.add_argument("--no-sheet", action="store_true", help="확인용 시트 만들지 않기")
    args = p.parse_args(argv)

    cfg = load_art_config(game)
    with open(game / "data/layout.json", encoding="utf-8") as f:
        layout = json.load(f)

    reports: list[Report] = []
    sheet_entries = []
    for src in sorted((raw / "chars").glob("*.png")):
        if args.ids and src.stem not in args.ids:
            continue
        try:
            r = import_char(src, game / "assets/chars", cfg, args)
        except Exception as e:  # 한 장이 실패해도 나머지는 계속
            r = Report(src.stem, warnings=[f"실패: {e}"])
        reports.append(r)
        if hasattr(r, "_image"):
            sheet_entries.append((r.name, r._image, r.warnings))
    for src in sorted((raw / "bg").glob("*.png")):
        if args.ids and src.stem not in args.ids:
            continue
        reports.append(import_bg(src, game / "assets/bg", cfg, args))

    for src in sorted((raw / "ui").glob("*.png")):
        if args.ids and src.stem not in args.ids:
            continue
        reports.append(import_ui(src, game / "assets/ui", args))
    icon_src = raw / "icon/icon.png"
    if icon_src.exists() and (not args.ids or "icon" in args.ids):
        reports.append(import_icon(icon_src, game / "icon.png", args))

    anchor = None
    anchor_path = raw / "_anchor/haetae.png"
    if anchor_path.exists():
        a = Image.open(anchor_path)
        a.load()
        anchor = trim(a.convert("RGBA") if has_transparent_background(a)
                      else remove_solid_background(a, args.tolerance, args.soft, args.holes, Report("anchor")), Report("anchor"))

    for r in reports:
        status = "확인 필요" if r.warnings else "OK"
        print(f"[{status}] {r.name}: {r.src_size[0]}x{r.src_size[1]} → {r.out_size[0]}x{r.out_size[1]}  ({r.method})")
        for w in r.warnings:
            print(f"    ! {w}")
    if not reports:
        print("art_raw/chars, art_raw/bg 에 PNG가 없습니다.")

    if not args.no_sheet and (sheet_entries or anchor is not None):
        path = contact_sheet(sheet_entries, anchor, cfg, layout, out_dir / "contact_sheet.png")
        print(f"확인용 시트: {path}")
    if reports and not args.dry_run:
        print("다음: Godot 에디터를 열거나 `GODOT --headless --path game --import` 로 새 그림을 가져오세요.")
    return reports


if __name__ == "__main__":
    run()
    sys.exit(0)
