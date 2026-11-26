#!/usr/bin/env python3
"""배경음 합성기: 해질녘 마당 — 굿거리 장단(12/8) 위에 가야금 가락, 평조(솔라도레미) 5음.
긴장 곡(yard_tense): 큰 웨이브·보스 때 — 자진모리처럼 빠른 장단, 계면조(라 중심, 구슬픈 조) 가락, 2장단마다 징.

외부 소리 없이 숫자로 만든 소리(CREDITS: 자체 제작). 같은 입력이면 항상 같은 파일.
이음새 없이 반복되게: 끝에서 울리던 소리(꼬리)는 앞쪽에 겹쳐 넣는다.
나중에 더 좋은 음악으로 바꾸려면 game/assets/music/<이름>.ogg 파일만 바꿔 넣으면 된다.

  python3 tools/make_bgm.py            # 모든 곡: yard·yard_tense(마당 1)·shrine·shrine_tense(마당 2)·palace·palace_tense(마당 3)·boss(우두머리) .ogg (ffmpeg 없으면 .wav)
  python3 tools/make_bgm.py yard_tense # 한 곡만
필요: numpy, (ogg로 줄이려면) ffmpeg
"""
from __future__ import annotations

import shutil
import subprocess
import sys
import wave
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent))
import make_sfx as sx  # noqa: E402  (북·나무·징 재료를 같이 씀)

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "game/assets/music"
SR = sx.SR
EIGHTH = 0.3                  # 8분음표(초). 굿거리 한 장단 = 12개 = 3.6초
BAR = EIGHTH * 12
BARS = 8
LOOP_SEC = BAR * BARS         # 28.8초
TAIL_SEC = 3.0                # 끝을 넘어 울리는 소리 → 앞으로 감음
PEAK = 0.7

NOTE = {"A2": 110.0, "C3": 130.81, "D3": 146.83, "E3": 164.81, "G3": 196.0, "A3": 220.0, "C4": 261.63, "D4": 293.66, "E4": 329.63,
        "G4": 392.0, "A4": 440.0, "C5": 523.25, "D5": 587.33, "E5": 659.26}

# 가락: (마디, 8분 위치, 음, 길이(8분 개수), 꾸밈) — 꾸밈: "v" 농현(떨기), "u" 밀어 올리기(추성)
# 앞 4마디가 묻고 뒤 4마디가 답해 으뜸음(솔)으로 돌아옴 → 다시 처음으로
MELODY = [
    (0, 0, "D5", 3, ""), (0, 3, "E5", 2, ""), (0, 5, "D5", 1, ""), (0, 6, "C5", 3, ""), (0, 9, "A4", 3, ""),
    (1, 0, "C5", 4, "v"), (1, 4, "A4", 1, ""), (1, 5, "G4", 1, ""), (1, 6, "A4", 6, "v"),
    (2, 0, "G4", 3, ""), (2, 3, "A4", 2, ""), (2, 5, "C5", 1, ""), (2, 6, "D5", 3, ""), (2, 9, "E5", 2, ""), (2, 11, "D5", 1, ""),
    (3, 0, "C5", 3, ""), (3, 3, "A4", 3, ""), (3, 6, "G4", 6, "v"),
    (4, 0, "E5", 3, "u"), (4, 3, "D5", 3, ""), (4, 6, "E5", 2, ""), (4, 8, "D5", 1, ""), (4, 9, "C5", 3, ""),
    (5, 0, "D5", 4, "v"), (5, 4, "C5", 1, ""), (5, 5, "A4", 1, ""), (5, 6, "C5", 6, "v"),
    (6, 0, "A4", 3, ""), (6, 3, "C5", 2, ""), (6, 5, "A4", 1, ""), (6, 6, "G4", 3, ""), (6, 9, "E4", 3, ""),
    (7, 0, "D4", 3, ""), (7, 3, "E4", 3, ""), (7, 6, "G4", 6, "v"),
]
# 낮은 줄: 마디마다 첫 박 솔, 셋째 박 레(5도) — 은은하게 받침
BASS = [(b, 0, "G3") for b in range(BARS)] + [(b, 6, "D3") for b in range(BARS)]
# 장구 굿거리(간단히): 덩=북+딱, 쿵=북, 덕=나무. (8분 위치, 소리)
JANGGU = [(0, "deong"), (3, "kung"), (5, "deok"), (6, "kung"), (7.5, "deok_s"), (8, "deok"), (9, "kung"), (11, "deok_s")]


def pluck(f0: float, sec: float, orn: str = "", bright: float = 1.0) -> np.ndarray:
    """가야금 뜯는 소리: 배음(높을수록 빨리 사라짐) + 손끝 잡음, 꾸밈(농현·추성)."""
    t = sx.t_axis(sec + 1.2)
    f = np.full_like(t, f0)
    if orn == "v":   # 농현: 뜯고 잠시 뒤부터 천천히 깊어지는 떨림
        depth = np.clip((t - 0.25) / 0.6, 0, 1) * 0.012
        f = f0 * (1 + depth * np.sin(2 * np.pi * 5.0 * t))
    elif orn == "u":   # 추성: 조금 아래에서 밀어 올림
        f = f0 * (1 - 0.03 * np.exp(-t / 0.08))
    phase = 2 * np.pi * np.cumsum(f) / SR
    out = np.zeros_like(t)
    for k, a in enumerate([1.0, 0.55, 0.32, 0.2, 0.12, 0.07], start=1):
        out += a * bright ** (k - 1) * np.sin(k * phase) * sx.decay(t, 2.2 / (1 + 0.6 * (k - 1)))
    out += sx.bandpass(sx.noise(len(t)), 1500, 5000) * sx.decay(t, 0.01) * 0.25
    # 다음 음 앞에서 손으로 살짝 누름(뭉개지지 않게)
    release = np.clip(1 - (t - sec) / 0.25, 0.0, 1.0)
    return out * release * np.minimum(1, t / 0.003)


def flute(f0: float, sec: float, orn: str = "") -> np.ndarray:
    """대금·피리 느낌의 부는 소리: 천천히 부풀고, 숨소리, 늦게 들어오는 떨림(농음). 2026-11-26"""
    t = sx.t_axis(sec + 0.35)
    f = np.full_like(t, f0)
    if orn == "v":
        depth = np.clip((t - 0.3) / 0.7, 0, 1) * 0.01
        f = f0 * (1 + depth * np.sin(2 * np.pi * 5.5 * t))
    elif orn == "u":
        f = f0 * (1 - 0.04 * np.exp(-t / 0.12))
    phase = 2 * np.pi * np.cumsum(f) / SR
    tone = np.sin(phase) + 0.35 * np.sin(2 * phase) + 0.12 * np.sin(3 * phase)
    env = np.minimum(1, t / 0.07) * np.clip(1 - (t - sec) / 0.3, 0.0, 1.0)
    breath = sx.bandpass(sx.noise(len(t)), 900, 3200) * (0.08 + 0.25 * np.exp(-t / 0.05))
    return (tone + breath) * env * 0.55


def shaman_bells() -> np.ndarray:
    """무당 방울 '찰랑': 높은 방울 여러 개가 조금씩 어긋나게."""
    return sx.at(0.9, *[(i * 0.035, sx.bell(f, 0.5) * 0.5) for i, f in enumerate([2300, 2650, 2480, 2900, 2550])])


def pyeonjong(f0: float) -> np.ndarray:
    """편종: 낮고 맑은 쇠 종(정악)."""
    return sx.bell(f0, 1.6)


def janggu(kind: str) -> np.ndarray:
    if kind == "deong":
        return sx.at(0.5, (0.0, sx.buk(95, 60, 0.5) * 0.55), (0.0, sx.wood_tok(0.7, 0.08) * 0.25))
    if kind == "kung":
        return sx.buk(85, 55, 0.45) * 0.45
    if kind == "deok":
        return sx.lowpass(sx.wood_tok(0.62, 0.07), 2500) * 0.35
    return sx.lowpass(sx.wood_tok(0.66, 0.05), 2200) * 0.18   # deok_s: 여린 덕


# ---------------------------------------------------------------- 긴장 곡 (2026-11-09 사용자: "1번 음악 진행해줘" — 큰 웨이브·보스 때)
# 자진모리처럼 빠르게(8분 0.2초, 한 장단 2.4초), 계면조: 라(A)를 중심으로 미·라·도·레, 떨고 밀어 올리는 꾸밈을 많이
TENSE_EIGHTH = 0.2
TENSE_MELODY = [
    (0, 0, "A4", 2, ""), (0, 2, "A4", 1, ""), (0, 3, "C5", 2, ""), (0, 5, "A4", 1, ""), (0, 6, "E5", 3, "u"), (0, 9, "D5", 2, ""), (0, 11, "C5", 1, ""),
    (1, 0, "A4", 3, ""), (1, 3, "E4", 3, ""), (1, 6, "A4", 6, "v"),
    (2, 0, "C5", 2, ""), (2, 2, "C5", 1, ""), (2, 3, "D5", 2, ""), (2, 5, "C5", 1, ""), (2, 6, "E5", 2, ""), (2, 8, "D5", 1, ""), (2, 9, "C5", 2, ""), (2, 11, "A4", 1, ""),
    (3, 0, "E5", 3, "u"), (3, 3, "D5", 3, ""), (3, 6, "C5", 3, ""), (3, 9, "A4", 3, "v"),
    (4, 0, "E5", 2, ""), (4, 2, "E5", 1, ""), (4, 3, "D5", 2, ""), (4, 5, "C5", 1, ""), (4, 6, "D5", 3, ""), (4, 9, "E5", 3, "v"),
    (5, 0, "C5", 2, ""), (5, 2, "A4", 1, ""), (5, 3, "C5", 2, ""), (5, 5, "D5", 1, ""), (5, 6, "E5", 6, "v"),
    (6, 0, "D5", 2, ""), (6, 2, "C5", 1, ""), (6, 3, "A4", 2, ""), (6, 5, "C5", 1, ""), (6, 6, "A4", 3, ""), (6, 9, "E4", 3, ""),
    (7, 0, "A4", 3, "u"), (7, 3, "C5", 3, ""), (7, 6, "A4", 6, "v"),
]
TENSE_BASS = [(b, p, "A3" if p in (0, 6) else "E3") for b in range(BARS) for p in (0, 3, 6, 9)]   # 박마다 라·미로 몰아침
TENSE_JANGGU = [(0, "deong"), (2, "deok"), (3, "kung"), (5, "deok"), (6, "deong"), (8, "deok"), (9, "kung"),
                (10, "deok_s"), (11, "deok")]
TENSE_GONG_BARS = (0, 2, 4, 6)   # 2장단마다 징

# ---------------------------------------------------------------- 마당별 곡 (2026-11-26 사용자: "A에서 사람 플레이뺴고 진행해줘" — 세 마당이 한 곡을 같이 쓰던 것)
# 마당 2 산속 서낭당: 느리고 신비롭게, 대금 가락 + 무당 방울, 라 중심
SHRINE_EIGHTH = 0.34
SHRINE_MELODY = [
    (0, 0, "E5", 6, "v"), (0, 6, "D5", 3, ""), (0, 9, "C5", 3, ""),
    (1, 0, "D5", 4, "u"), (1, 4, "C5", 2, ""), (1, 6, "A4", 6, "v"),
    (2, 0, "C5", 3, ""), (2, 3, "D5", 3, ""), (2, 6, "E5", 3, ""), (2, 9, "D5", 3, ""),
    (3, 0, "C5", 6, "v"), (3, 6, "A4", 6, ""),
    (4, 0, "A4", 3, ""), (4, 3, "C5", 3, ""), (4, 6, "D5", 6, "u"),
    (5, 0, "E5", 4, "v"), (5, 4, "D5", 2, ""), (5, 6, "C5", 3, ""), (5, 9, "D5", 3, ""),
    (6, 0, "C5", 3, ""), (6, 3, "A4", 3, ""), (6, 6, "G4", 6, "v"),
    (7, 0, "A4", 12, "v"),
]
SHRINE_BASS = [(b, 0, "A3") for b in range(BARS)] + [(b, 6, "E3") for b in range(BARS)]
SHRINE_JANGGU = [(0, "kung"), (6, "deok_s"), (9, "deok")]

# 마당 3 밤의 궁궐: 아주 느리고 의젓하게(정악), 피리 가락 + 편종, 솔 중심 평조
PALACE_EIGHTH = 0.42
PALACE_BARS = 6
PALACE_MELODY = [
    (0, 0, "G4", 6, "v"), (0, 6, "A4", 3, ""), (0, 9, "C5", 3, ""),
    (1, 0, "D5", 6, "v"), (1, 6, "C5", 6, ""),
    (2, 0, "E5", 4, "u"), (2, 4, "D5", 2, ""), (2, 6, "C5", 6, "v"),
    (3, 0, "A4", 6, ""), (3, 6, "C5", 3, ""), (3, 9, "A4", 3, ""),
    (4, 0, "G4", 4, ""), (4, 4, "A4", 2, ""), (4, 6, "D4", 6, "v"),
    (5, 0, "G4", 12, "v"),
]
PALACE_BASS = [(b, 0, "G3") for b in range(PALACE_BARS)] + [(b, 6, "D3") for b in range(PALACE_BARS)]
PALACE_JANGGU = [(0, "kung"), (6, "deok_s")]

# 궁궐 긴장 곡: 계면조, 편종이 마디 첫 박을 짚음
PALACE_TENSE_MELODY = [
    (0, 0, "E5", 3, "u"), (0, 3, "D5", 3, ""), (0, 6, "C5", 2, ""), (0, 8, "D5", 1, ""), (0, 9, "E5", 3, "v"),
    (1, 0, "A4", 3, ""), (1, 3, "C5", 3, ""), (1, 6, "D5", 6, "v"),
    (2, 0, "E5", 2, ""), (2, 2, "D5", 1, ""), (2, 3, "C5", 2, ""), (2, 5, "A4", 1, ""), (2, 6, "C5", 3, ""), (2, 9, "D5", 3, ""),
    (3, 0, "E5", 6, "u"), (3, 6, "D5", 3, ""), (3, 9, "C5", 3, ""),
    (4, 0, "A4", 2, ""), (4, 2, "C5", 1, ""), (4, 3, "D5", 2, ""), (4, 5, "E5", 1, ""), (4, 6, "D5", 3, ""), (4, 9, "C5", 3, "v"),
    (5, 0, "D5", 3, ""), (5, 3, "C5", 3, ""), (5, 6, "A4", 6, "v"),
    (6, 0, "C5", 2, ""), (6, 2, "D5", 1, ""), (6, 3, "E5", 3, "u"), (6, 6, "D5", 2, ""), (6, 8, "C5", 1, ""), (6, 9, "D5", 3, ""),
    (7, 0, "A4", 3, ""), (7, 3, "E4", 3, ""), (7, 6, "A4", 6, "v"),
]

# 우두머리 곡(그슨대·이무기·대적): 빠르고 무겁게 — 박마다 북, 마디마다 징, 낮은 줄이 몰아침
BOSS_EIGHTH = 0.19
BOSS_MELODY = [
    (0, 0, "A4", 3, "u"), (0, 3, "A4", 3, ""), (0, 6, "C5", 3, ""), (0, 9, "A4", 3, ""),
    (1, 0, "E4", 6, "v"), (1, 6, "D4", 6, "v"),
    (2, 0, "A4", 2, ""), (2, 2, "C5", 1, ""), (2, 3, "D5", 3, "u"), (2, 6, "C5", 3, ""), (2, 9, "A4", 3, ""),
    (3, 0, "E5", 6, "v"), (3, 6, "D5", 3, ""), (3, 9, "C5", 3, ""),
    (4, 0, "E5", 3, "u"), (4, 3, "E5", 3, ""), (4, 6, "D5", 3, ""), (4, 9, "C5", 3, ""),
    (5, 0, "A4", 6, "v"), (5, 6, "E4", 6, ""),
    (6, 0, "C5", 2, ""), (6, 2, "D5", 1, ""), (6, 3, "E5", 2, ""), (6, 5, "D5", 1, ""), (6, 6, "C5", 3, ""), (6, 9, "D5", 3, ""),
    (7, 0, "A4", 12, "v"),
]
BOSS_BASS = [(b, p, "A2" if p in (0, 6) else "E3") for b in range(BARS) for p in (0, 3, 6, 9)]
BOSS_JANGGU = [(0, "deong"), (1.5, "deok_s"), (3, "kung"), (4.5, "deok_s"), (6, "deong"), (7.5, "deok_s"), (9, "kung"), (10.5, "deok")]

TRACKS = {
    "yard": {"eighth": EIGHTH, "melody": MELODY, "bass": BASS, "janggu": JANGGU, "gong_bars": (), "bass_len": 6, "bass_gain": 0.28},
    "yard_tense": {"eighth": TENSE_EIGHTH, "melody": TENSE_MELODY, "bass": TENSE_BASS, "janggu": TENSE_JANGGU,
                   "gong_bars": TENSE_GONG_BARS, "bass_len": 3, "bass_gain": 0.3},
    "shrine": {"eighth": SHRINE_EIGHTH, "melody": SHRINE_MELODY, "bass": SHRINE_BASS, "janggu": SHRINE_JANGGU, "gong_bars": (),
               "bass_len": 6, "bass_gain": 0.22, "lead": "flute", "shaman_bars": (0, 4)},
    "shrine_tense": {"eighth": 0.21, "melody": TENSE_MELODY, "bass": TENSE_BASS, "janggu": TENSE_JANGGU, "gong_bars": (),
                     "bass_len": 3, "bass_gain": 0.3, "lead": "both", "shaman_bars": (0, 2, 4, 6)},
    "palace": {"eighth": PALACE_EIGHTH, "melody": PALACE_MELODY, "bass": PALACE_BASS, "janggu": PALACE_JANGGU, "gong_bars": (),
               "bass_len": 6, "bass_gain": 0.22, "lead": "flute", "bars": PALACE_BARS, "jong": True},
    "palace_tense": {"eighth": 0.22, "melody": PALACE_TENSE_MELODY, "bass": TENSE_BASS, "janggu": TENSE_JANGGU, "gong_bars": (0, 4),
                     "bass_len": 3, "bass_gain": 0.3, "lead": "both", "jong": True},
    "boss": {"eighth": BOSS_EIGHTH, "melody": BOSS_MELODY, "bass": BOSS_BASS, "janggu": BOSS_JANGGU, "gong_bars": tuple(range(BARS)),
             "bass_len": 3, "bass_gain": 0.36, "lead": "both"},
}


def bars(track: str = "yard") -> int:
    return int(TRACKS[track].get("bars", BARS))


def loop_sec(track: str = "yard") -> float:
    return TRACKS[track]["eighth"] * 12 * bars(track)


def render(track: str = "yard") -> np.ndarray:
    t = TRACKS[track]
    eighth = t["eighth"]
    bar_sec = eighth * 12
    sx.rng = np.random.default_rng(20261108)   # 잡음(손끝·북 가죽)도 매번 같게
    n = int(SR * (loop_sec(track) + TAIL_SEC))
    out = np.zeros(n)

    def put(start_sec: float, x: np.ndarray, gain: float) -> None:
        i = int(SR * start_sec)
        m = min(len(x), n - i)
        out[i:i + m] += x[:m] * gain

    lead = t.get("lead", "pluck")
    for bar, pos, note, dur, orn in t["melody"]:
        at_sec = bar * bar_sec + pos * eighth
        if lead in ("pluck", "both"):
            put(at_sec, pluck(NOTE[note], dur * eighth, orn), 0.5 if lead == "pluck" else 0.35)
        if lead in ("flute", "both"):
            put(at_sec, flute(NOTE[note], dur * eighth, orn), 0.5 if lead == "flute" else 0.3)
        if t.get("jong") and pos == 0:
            put(at_sec, pyeonjong(NOTE[note] * 2), 0.18)
    for bar in t.get("shaman_bars", ()):
        put(bar * bar_sec, shaman_bells(), 0.22)
    for bar, pos, note in t["bass"]:
        put(bar * bar_sec + pos * eighth, pluck(NOTE[note], t["bass_len"] * eighth, "", bright=0.6), t["bass_gain"])
    for bar in range(bars(track)):
        for pos, kind in t["janggu"]:
            put(bar * bar_sec + pos * eighth, janggu(kind), 1.0)
    for bar in t["gong_bars"]:
        put(bar * bar_sec, sx.gong(98, 2.6, 0.015), 0.3)
    # 이음새: 끝을 넘은 꼬리를 앞으로 겹침 → 반복될 때 끊김 없음
    loop_n = int(SR * loop_sec(track))
    loop = out[:loop_n].copy()
    tail = out[loop_n:]
    loop[:len(tail)] += tail
    loop -= np.mean(loop)
    return loop * (PEAK / np.max(np.abs(loop)))


def check(x: np.ndarray) -> list[str]:
    """들을 수 없으니 수치로: 클리핑, 이음새(끝→처음 튐), 음량."""
    warns = []
    if np.max(np.abs(x)) > 0.99:
        warns.append("클리핑")
    jump = abs(x[0] - x[-1])
    step = np.percentile(np.abs(np.diff(x)), 99.9)
    if jump > step * 2:
        warns.append(f"이음새가 튐({jump:.3f})")
    rms = 20 * np.log10(np.sqrt(np.mean(x ** 2)))
    if not -26 < rms < -10:
        warns.append(f"음량 이상(RMS {rms:.1f}dB)")
    return warns


def write(x: np.ndarray, name: str = "yard") -> Path:
    OUT.mkdir(parents=True, exist_ok=True)
    wav = OUT / f"{name}.wav"
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(str(wav), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())
    if shutil.which("ffmpeg"):
        ogg = OUT / f"{name}.ogg"
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", str(wav), "-c:a", "libvorbis", "-q:a", "4", str(ogg)], check=True)
        wav.unlink()
        return ogg
    return wav


def main(names: list[str]) -> int:
    bad = 0
    for name in TRACKS:
        if names and name not in names:
            continue
        x = render(name)
        warns = check(x)
        path = write(x, name)
        rms = 20 * np.log10(np.sqrt(np.mean(x ** 2)))
        print(f"[{'확인 필요' if warns else 'OK'}] {path.relative_to(ROOT)}: {len(x) / SR:.1f}초, RMS {rms:.1f}dB {' '.join(warns)}")
        bad += bool(warns)
    return bad


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
