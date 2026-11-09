class_name Stars
extends RefCounted
## 별 3개(2026-11-09 사용자: "로드맵 대기열에 넣고 2번부터 진행해줘" — 로드맵 2a, 다시 할 이유).
## 조건은 data/balance.json stars(차례대로 별 1·2·3). 판이 끝난 뒤 sim 값만 읽어 판정한다(화면과 무관).
##   clear: 마당을 지킴 / no_amakki: 액막이 안 쓰고 지킴 / far_from_wall: 잡귀가 담장 cells칸 안에 한 번도 안 옴


static func evaluate(sim: BattleSim, won: bool) -> Array[bool]:
	var out: Array[bool] = []
	for c in sim.balance["stars"]:
		var ok := won
		match c["type"]:
			"no_amakki":
				ok = won and sim.amakki_used_count() == 0
			"far_from_wall":
				ok = won and sim.closest_spirit_x >= float(c["cells"])
		out.append(ok)
	return out


static func count(earned: Array) -> int:
	var n := 0
	for e in earned:
		n += int(bool(e))
	return n
