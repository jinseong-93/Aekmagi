#!/usr/bin/env python3
"""플레이 기록(play_log.jsonl)을 판별로 정리한다. (2026-11-26 사용자: "플레이 기록 진행해줘")

게임 설정 창의 "플레이 기록 → 복사"로 받은 글을 파일로 저장한 뒤:
  python3 tools/play_log_report.py 기록.jsonl [기록2.jsonl …]   # 여러 사람 것을 한꺼번에
  python3 tools/play_log_report.py 기록.jsonl --by-player        # 파일(사람)마다 따로

판별로: 도전 수 · 처음 이길 때까지 도전 수 · 이긴/진/다시 하기/나감/꺼짐 수 · 이기기까지 걸린 실제 시간 ·
진 원인(넘은 잡귀·줄) · 액막이를 쓴 판 비율과 평균 시각 · 빨리 감기 비율 · 처음 30초에 가장 많이 놓은 수호물.
끝에 "어디서 그만뒀나"(마지막 기록이 이기지 못한 판)를 보여 준다. 출력은 마크다운 표.
필요: 파이썬 표준 라이브러리만.
"""
from __future__ import annotations

import argparse
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path


def load(paths: list[Path]) -> list[dict]:
    out = []
    for p in paths:
        for line in p.read_text(encoding="utf-8").splitlines():
            line = line.strip()
            if not line:
                continue
            try:
                d = json.loads(line)
            except json.JSONDecodeError:
                continue
            if isinstance(d, dict) and "stage" in d:
                d["_who"] = p.stem
                out.append(d)
    return out


def stage_rows(recs: list[dict]) -> list[dict]:
    by_stage: dict[str, list[dict]] = defaultdict(list)
    for r in recs:
        by_stage[r["stage"]].append(r)
    rows = []
    for stage in sorted(by_stage):
        rs = by_stage[stage]
        res = Counter(r["result"] for r in rs)
        # 처음 이길 때까지 도전 수(사람마다 따로 세어 평균)
        first_win = []
        for who in sorted({r["_who"] for r in rs}):
            n = 0
            for r in rs:
                if r["_who"] != who:
                    continue
                n += 1
                if r["result"] == "win":
                    first_win.append(n)
                    break
        wins = [r for r in rs if r["result"] == "win"]
        played = [r for r in rs if r["result"] in ("win", "lose")]
        lose_by = Counter((r.get("breach_by") or "?") for r in rs if r["result"] == "lose")
        lose_row = Counter(int(r.get("breach_row", -1)) + 1 for r in rs if r["result"] == "lose")
        amakki_games = [r for r in played if r.get("amakki")]
        amakki_t = [a[0] for r in amakki_games for a in r["amakki"]]
        ff = sum(float(r.get("ff_sec", 0)) for r in played)
        total = sum(float(r.get("play_sec", 0)) for r in played)
        first = Counter(g for r in rs for g in r.get("first_placed", []))
        rows.append({
            "stage": stage,
            "tries": len(rs),
            "first_win": (sum(first_win) / len(first_win)) if first_win else None,
            "win": res["win"], "lose": res["lose"], "retry": res["retry"], "quit": res["quit"], "closed": res["closed"],
            "win_min": (sum(float(r.get("play_sec", 0)) for r in wins) / len(wins) / 60.0) if wins else None,
            "lose_by": ", ".join(f"{k}×{v}" for k, v in lose_by.most_common(3)),
            "lose_row": ", ".join(f"{k}줄×{v}" for k, v in sorted(lose_row.items())),
            "amakki": f"{len(amakki_games)}/{len(played)}" + (f" (평균 {sum(amakki_t) / len(amakki_t):.0f}초)" if amakki_t else ""),
            "ff": f"{ff / total:.0%}" if total > 0 else "-",
            "first": ", ".join(f"{k}×{v}" for k, v in first.most_common(3)),
        })
    return rows


def where_stopped(recs: list[dict]) -> list[str]:
    last: dict[str, dict] = {}
    for r in recs:
        last[r["_who"]] = r
    return [f"{who}: {r['stage']} ({r['result']})" for who, r in sorted(last.items()) if r["result"] != "win"]


def fmt(v, spec: str = "") -> str:
    if v is None:
        return "-"
    return format(v, spec) if spec else str(v)


def report(recs: list[dict], title: str = "플레이 기록") -> str:
    lines = [f"## {title} ({len(recs)}판, {len({r['_who'] for r in recs})}명)", "",
             "| 판 | 도전 | 첫 승까지 | 이김 | 짐 | 다시 | 나감 | 꺼짐 | 이긴 판 시간(분) | 진 원인(잡귀) | 진 줄 | 액막이 쓴 판 | 빨리 감기 | 처음 30초에 놓은 것 |",
             "|---|---|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for r in stage_rows(recs):
        lines.append(f"| {r['stage']} | {r['tries']} | {fmt(r['first_win'], '.1f')} | {r['win']} | {r['lose']} | {r['retry']} | {r['quit']} | "
                     f"{r['closed']} | {fmt(r['win_min'], '.1f')} | {r['lose_by'] or '-'} | {r['lose_row'] or '-'} | {r['amakki']} | {r['ff']} | {r['first'] or '-'} |")
    stopped = where_stopped(recs)
    lines += ["", "그만둔 곳(마지막 기록이 이기지 못한 판): " + ("; ".join(stopped) if stopped else "없음")]
    return "\n".join(lines)


def main(argv: list[str] | None = None) -> str:
    ap = argparse.ArgumentParser(description="플레이 기록을 판별로 정리")
    ap.add_argument("files", nargs="+", type=Path)
    ap.add_argument("--by-player", action="store_true", help="파일(사람)마다 따로 표를 만든다")
    a = ap.parse_args(argv)
    recs = load(a.files)
    if a.by_player:
        out = "\n\n".join(report([r for r in recs if r["_who"] == who], who) for who in sorted({r["_who"] for r in recs}))
    else:
        out = report(recs)
    print(out)
    return out


if __name__ == "__main__":
    main()
    sys.exit(0)
