#!/usr/bin/env python3
"""효과음 합성기: 한국 전통 악기 느낌(징·북·방울·나무)으로 게임 효과음을 만든다 → game/assets/sfx/<이름>.wav

외부 소리 파일 없이 숫자로 만든 소리라 라이선스 걱정이 없다(CREDITS: 자체 제작).
나중에 더 좋은 녹음(CC0 등)으로 바꾸려면 같은 이름의 .wav/.ogg 파일만 바꿔 넣으면 된다.
같은 입력이면 항상 같은 파일(난수 시드 고정).

  python3 tools/make_sfx.py            # 전부 만들기
  python3 tools/make_sfx.py gong bell  # 일부만
필요: numpy
"""
from __future__ import annotations

import sys
import wave
from pathlib import Path

import numpy as np

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "game/assets/sfx"
SR = 44100
PEAK = 0.85            # 최대 음량(클리핑 여유)
FADE_IN = 0.002        # 시작 '뚝' 방지
FADE_OUT = 0.015       # 끝 '뚝' 방지

rng = np.random.default_rng(20261108)


# ---------------------------------------------------------------- 재료

def t_axis(sec: float) -> np.ndarray:
    return np.arange(int(SR * sec)) / SR


def decay(t: np.ndarray, sec: float) -> np.ndarray:
    """sec 동안 약 -60dB까지 줄어드는 지수 감쇠."""
    return np.exp(-6.9 * t / max(sec, 1e-4))


def partials(t: np.ndarray, f0: float, ratios, amps, decays, bend: float = 0.0) -> np.ndarray:
    """금속·나무처럼 배음이 정수배가 아닌 소리. bend: 초당 음높이 변화 비율(징의 '우웅' 떨림)."""
    out = np.zeros_like(t)
    for r, a, d in zip(ratios, amps, decays):
        f = f0 * r * (1.0 + bend * t)
        phase = 2 * np.pi * np.cumsum(f) / SR
        out += a * np.sin(phase) * decay(t, d)
    return out


def sweep(t: np.ndarray, f_start: float, f_end: float) -> np.ndarray:
    f = f_start * (f_end / f_start) ** (t / max(t[-1], 1e-6))
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def noise(n: int) -> np.ndarray:
    return rng.uniform(-1.0, 1.0, n)


def lowpass(x: np.ndarray, cutoff: float | np.ndarray) -> np.ndarray:
    """한 극 저역 통과. cutoff는 고정값 또는 표본마다 바뀌는 배열(쓸고 지나가는 소리)."""
    c = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
    a = 1.0 - np.exp(-2 * np.pi * c / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def bandpass(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    return lowpass(x, hi) - lowpass(x, lo)


def at(total_sec: float, *pieces: tuple[float, np.ndarray]) -> np.ndarray:
    """(시작 초, 소리) 조각들을 한 줄로 섞기."""
    out = np.zeros(int(SR * total_sec))
    for start, x in pieces:
        i = int(SR * start)
        n = min(len(x), len(out) - i)
        out[i:i + n] += x[:n]
    return out


def finish(x: np.ndarray) -> np.ndarray:
    x = x - np.mean(x)                      # 직류 성분 제거
    n_in, n_out = int(SR * FADE_IN), int(SR * FADE_OUT)
    x[:n_in] *= np.linspace(0, 1, n_in)
    x[-n_out:] *= np.linspace(1, 0, n_out)
    peak = np.max(np.abs(x))
    return x * (PEAK / peak) if peak > 0 else x


# ---------------------------------------------------------------- 소리들

def wood_tok(pitch: float = 1.0, sec: float = 0.09) -> np.ndarray:
    """목탁·나무토막 '톡'."""
    t = t_axis(sec)
    body = partials(t, 820 * pitch, [1, 2.3, 3.9], [1, 0.45, 0.2], [0.07, 0.04, 0.02])
    click = bandpass(noise(len(t)), 1500, 5000) * decay(t, 0.012) * 0.6
    return body + click


def bell(f0: float = 1900, sec: float = 0.55) -> np.ndarray:
    """작은 방울 '딸랑'(배음이 정수배가 아닌 금속)."""
    t = t_axis(sec)
    return partials(t, f0, [1, 2.76, 5.40, 8.93], [1, 0.5, 0.25, 0.12], [sec, sec * 0.6, sec * 0.35, sec * 0.2])


def gong(f0: float = 110, sec: float = 2.6, bend: float = 0.02) -> np.ndarray:
    """징 '징~': 낮은 금속 배음 + 살짝 올라가는 떨림."""
    t = t_axis(sec)
    tone = partials(t, f0, [1, 1.52, 2.0, 2.76, 3.4, 4.2], [1, 0.6, 0.5, 0.35, 0.25, 0.15],
                    [sec, sec * 0.8, sec * 0.7, sec * 0.5, sec * 0.35, sec * 0.25], bend=bend)
    hit = bandpass(noise(len(t)), 200, 3000) * decay(t, 0.05) * 0.4
    swell = np.minimum(1.0, t / 0.03)       # 채로 친 뒤 부풀어 오르는 느낌
    return tone * swell + hit


def buk(f_hi: float = 120, f_lo: float = 62, sec: float = 0.7) -> np.ndarray:
    """북 '둥': 음높이가 떨어지는 낮은 소리 + 가죽 치는 잡음."""
    t = t_axis(sec)
    tone = sweep(t, f_hi, f_lo) * decay(t, sec * 0.8)
    skin = lowpass(noise(len(t)), 900) * decay(t, 0.04) * 0.8
    return tone + skin


def room(x: np.ndarray, mix: float = 0.25, sec: float = 0.8) -> np.ndarray:
    """작은 방 울림(잔향): 줄어드는 잡음을 충격 응답으로 접음. 합성 소리의 '마른' 느낌을 줄인다(2026-11-26)."""
    t = t_axis(sec)
    ir = lowpass(noise(len(t)), 3500) * decay(t, sec)
    ir /= np.sqrt(np.sum(ir ** 2)) + 1e-9
    n = len(x) + len(ir) - 1
    wet = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    dry = np.concatenate([x, np.zeros(len(ir) - 1)])
    wet *= (np.max(np.abs(dry)) / (np.max(np.abs(wet)) + 1e-9))
    out = dry * (1 - mix) + wet * mix
    keep = min(len(out), len(x) + len(ir) // 2, int(SR * 2.95))   # 꼬리는 반만(끝은 finish가 줄임), 3초 안
    out = out[:keep]
    tail = min(int(SR * 0.15), keep // 4)
    out[-tail:] *= np.linspace(1, 0, tail)
    return out


def whoosh(sec: float = 0.45, lo: float = 300, hi: float = 2500) -> np.ndarray:
    """바람 '휙': 걸러진 잡음의 높이가 올라갔다 내려감."""
    t = t_axis(sec)
    env = np.sin(np.pi * t / t[-1]) ** 1.5
    cut = lo + (hi - lo) * env
    return lowpass(noise(len(t)), cut) * env


def grains(sec: float, count: int, f_lo: float = 3000, f_hi: float = 9000, grain: float = 0.012) -> np.ndarray:
    """알갱이 소리(소금 뿌리기): 짧고 높은 '사각' 조각을 흩뿌림."""
    out = np.zeros(int(SR * sec))
    g = bandpass(noise(int(SR * grain)), f_lo, f_hi) * decay(t_axis(grain), grain)
    for _ in range(count):
        i = int(rng.uniform(0, len(out) - len(g)))
        out[i:i + len(g)] += g * rng.uniform(0.4, 1.0)
    return out * np.sin(np.pi * np.linspace(0, 1, len(out))) ** 0.5


def crackle(sec: float = 0.5) -> np.ndarray:
    """불 '화르륵': 낮게 웅웅대는 걸러진 잡음 + 타닥거리는 튐."""
    t = t_axis(sec)
    env = np.minimum(1, t / 0.08) * decay(t, sec * 1.2)
    roar = lowpass(noise(len(t)), 700 + 900 * env) * env
    pops = np.zeros(len(t))
    for _ in range(int(sec * 30)):
        i = int(rng.uniform(0, len(t) - 200))
        pops[i:i + 200] += bandpass(noise(200), 1500, 6000) * decay(t_axis(200 / SR), 0.003) * rng.uniform(0.3, 1.0)
    return roar + pops * 0.5


SOUNDS = {
    # 일반 사건(자주, 작게)
    "ui_tap": lambda: wood_tok(1.6, 0.05),
    "place": lambda: at(0.16, (0.0, wood_tok(1.0, 0.1)), (0.04, wood_tok(0.75, 0.1) * 0.6)),
    "collect": lambda: at(0.5, (0.0, bell(2100, 0.35)), (0.07, bell(2600, 0.4) * 0.8)),
    "shoot": lambda: (lambda t: lowpass(noise(len(t)), 2500 * np.exp(-t / 0.05) + 300) * decay(t, 0.12))(t_axis(0.14)),
    "shoot_light": lambda: (lambda t: partials(t, 1250, [1, 2.0, 3.01], [1, 0.4, 0.15], [0.2, 0.12, 0.06]) * np.minimum(1, t / 0.01))(t_axis(0.24)),
    "hit": lambda: (lambda t: sweep(t, 220, 90) * decay(t, 0.08) + lowpass(noise(len(t)), 1200) * decay(t, 0.02) * 0.6)(t_axis(0.1)),
    "reject": lambda: at(0.22, (0.0, wood_tok(0.45, 0.08)), (0.09, wood_tok(0.4, 0.1))),
    # 중요 사건
    "spirit_die": lambda: room((lambda t: sweep(t, 620, 180) * decay(t, 0.4) * (1 + 0.3 * np.sin(2 * np.pi * 9 * t))
                           + bandpass(noise(len(t)), 300, 2500) * decay(t, 0.25) * 0.35)(t_axis(0.45)), 0.18, 0.4),
    "guardian_die": lambda: room(at(0.35, (0.0, bandpass(noise(int(SR * 0.08)), 800, 6000) * decay(t_axis(0.08), 0.05)),
                               (0.0, wood_tok(0.5, 0.3))), 0.2, 0.4),
    "emergency": lambda: room(at(2.2, (0.0, gong(150, 2.2, 0.03)), (0.0, bell(1700, 0.5) * 0.4)), 0.3, 0.9),
    "big_wave": lambda: room(at(1.6, (0.0, buk()), (0.35, buk() * 0.8), (0.6, buk() * 0.85), (0.8, buk() * 0.9), (1.0, buk(130, 60, 0.6))), 0.3, 0.8),
    "smash_windup": lambda: (lambda t: lowpass(noise(len(t)), 300 + 2500 * t / t[-1]) * np.minimum(1, t / 0.6) * 0.6)(t_axis(0.9)),
    "smash": lambda: room(at(0.9, (0.0, buk(140, 50, 0.9)), (0.0, bandpass(noise(int(SR * 0.15)), 200, 4000) * decay(t_axis(0.15), 0.08) * 0.8)), 0.25, 0.6),
    "split": lambda: room((lambda t: bandpass(noise(len(t)), 150, 1500) * np.sin(np.pi * t / t[-1]) * 0.9
                      + sweep(t, 90, 45) * decay(t, 0.5))(t_axis(0.6)), 0.2, 0.5),
    "boss_appear": lambda: room(at(2.6, (0.0, gong(70, 2.6, -0.01)), (0.0, buk(90, 40, 1.0))), 0.3, 0.9),
    # 마당 2(2026-11-26 — 그림 연출만 있고 소리가 없던 사건)
    "thorn": lambda: at(0.12, (0.0, wood_tok(2.2, 0.05)), (0.0, bandpass(noise(int(SR * 0.03)), 3000, 8000) * decay(t_axis(0.03), 0.01) * 0.7)),
    "count": lambda: at(0.3, (0.0, wood_tok(1.9, 0.06)), (0.13, wood_tok(1.5, 0.07) * 0.8)),
    "salt": lambda: grains(0.35, 40) + whoosh(0.35, 1500, 5000) * 0.25,
    "steal": lambda: at(0.5, (0.0, bell(2500, 0.3)[::-1] * 0.7), (0.28, wood_tok(1.2, 0.08))),
    "lane_hop": lambda: at(0.7, (0.0, whoosh(0.5, 200, 1800)), (0.4, buk(110, 70, 0.3) * 0.7)),
    # 마당 3
    "reveal": lambda: at(0.7, (0.0, lowpass(noise(int(SR * 0.25)), 1500) * decay(t_axis(0.25), 0.1)), (0.05, bell(1500, 0.6) * 0.6)),
    "fire_breath": lambda: crackle(0.55),
    "scare": lambda: (lambda t: partials(t, 660, [1, 2.1, 3.3], [1, 0.45, 0.2], [0.9, 0.5, 0.3]) * (1 + 0.25 * np.sin(2 * np.pi * 7 * t)))(t_axis(0.9)),
    "sick": lambda: (lambda t: sweep(t, 420, 240) * decay(t, 0.7) * (0.6 + 0.4 * np.sin(2 * np.pi * 6 * t))
                     + bandpass(noise(len(t)), 300, 1200) * decay(t, 0.4) * 0.25)(t_axis(0.7)),
    "ward": lambda: room(at(0.4, (0.0, wood_tok(0.6, 0.16)), (0.03, whoosh(0.3, 400, 2200) * 0.6)), 0.2, 0.4),
    "heads_shed": lambda: room(at(1.6, (0.0, buk(100, 45, 0.8)), (0.0, gong(95, 1.4, -0.02) * 0.5),
                                  (0.05, lowpass(noise(int(SR * 0.4)), 900) * decay(t_axis(0.4), 0.2) * 0.6)), 0.3, 0.8),
    # 클라이맥스
    "win": lambda: room(at(1.6, *[(i * 0.11, bell(f, 0.6) * 0.8) for i, f in enumerate([1319, 1568, 1760, 2093, 2349])],
                      (0.55, gong(220, 1.0, 0.0) * 0.5)), 0.28, 0.9),
    "lose": lambda: room(at(2.4, (0.0, gong(82, 2.4, -0.04)), (0.0, buk(80, 40, 1.2) * 0.7)), 0.3, 0.9),
}


def write_wav(path: Path, x: np.ndarray) -> None:
    data = (np.clip(x, -1, 1) * 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def check(name: str, x: np.ndarray) -> list[str]:
    """들을 수 없으니 수치로라도: 길이·클리핑·시작/끝 잡음·무음 여부."""
    warns = []
    if np.max(np.abs(x)) > 0.99:
        warns.append("클리핑")
    if abs(x[0]) > 0.01 or abs(x[-1]) > 0.01:
        warns.append("시작/끝이 0이 아님(뚝 소리)")
    if np.sqrt(np.mean(x ** 2)) < 0.01:
        warns.append("거의 무음")
    if len(x) / SR > 3.0:
        warns.append("3초보다 김")
    return warns


def main(names: list[str]) -> int:
    OUT.mkdir(parents=True, exist_ok=True)
    bad = 0
    for name, make in SOUNDS.items():
        if names and name not in names:
            continue
        x = finish(make())
        warns = check(name, x)
        write_wav(OUT / f"{name}.wav", x)
        rms = 20 * np.log10(np.sqrt(np.mean(x ** 2)) + 1e-9)
        print(f"[{'확인 필요' if warns else 'OK'}] {name}: {len(x) / SR:.2f}초, RMS {rms:.1f}dB {' '.join(warns)}")
        bad += bool(warns)
    return bad


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
