extends Node
## 체험판/전체판과 구매(2026-12-08 사용자: "이 방식으로 확정하고 1번부터 진행해줘" — 무료 다운로드 + 한 번 구매로 전체 열기).
## - 모바일 빌드는 체험판: 무료 마당(data/store.json free_yards)과 무료 도전 판만 할 수 있고, 나머지는 "전체 열기" 한 번 구매로.
##   PC·에디터·테스트 빌드는 전체판(내보내기 기능 태그 "trial"이면 PC에서도 체험판, "full"이면 모바일에서도 전체판).
## - 산 기록은 저장(full_unlocked)에 남기고, 스토어 구매 복원으로 되살린다.
## - 결제는 공급자(provider)에 맡긴다. 지금은 가짜 공급자(바로 성공 — PC·디버그 빌드에서 흐름 확인용)와
##   "결제 준비 중" 공급자(모바일 릴리스 빌드 — iOS 결제를 붙이기 전까지 실제로는 못 삼)뿐. iOS StoreKit은 다음 단계에서 붙인다.
## 판정(core)과 무관: 어느 판에 들어갈 수 있는지만 정한다.

signal changed                       # 전체판이 됨(구매·복원 성공)
signal failed(reason: String)        # "cancelled" | "unavailable" | "nothing_to_restore"

const DATA_PATH := "res://data/store.json"

var cfg: Dictionary = {}
var force_trial := false             # 테스트용: PC에서도 체험판처럼
var provider: StoreProvider
var busy := false                    # 구매·복원 처리 중(버튼을 막는 데 씀)


func _ready() -> void:
	var d: Variant = DataLoader.load_json(DATA_PATH)
	cfg = d if d is Dictionary else {}
	provider = FakeProvider.new() if (not OS.has_feature("mobile") or OS.is_debug_build()) else UnavailableProvider.new()


func is_trial_build() -> bool:
	if force_trial or OS.has_feature("trial"):
		return true
	return OS.has_feature("mobile") and not OS.has_feature("full")


## 전체판인지(체험판 빌드에서 샀거나, 처음부터 전체판 빌드).
func is_full() -> bool:
	return not is_trial_build() or bool(SaveManager.data.get("full_unlocked", false))


func is_free_yard(yard: String) -> bool:
	return cfg.get("free_yards", []).has(yard)


## 이 판에 들어갈 수 있는지(차례로 열린 것과는 따로 — 그건 SaveManager.is_unlocked).
func can_play(stage_id: String) -> bool:
	if is_full():
		return true
	if DataLoader.is_challenge(stage_id):
		return cfg.get("free_challenges", []).has(stage_id)
	return is_free_yard(str(DataDB.get_stage(stage_id).get("yard", "folk")))


func price_text() -> String:
	var p := provider.price_text(str(cfg.get("product_id", ""))) if provider else ""
	return p if p != "" else Lang.t(str(cfg.get("price_fallback", "")))


func purchase() -> void:
	if busy or is_full():
		return
	busy = true
	provider.purchase(str(cfg.get("product_id", "")), _on_result)


func restore() -> void:
	if busy:
		return
	busy = true
	provider.restore(str(cfg.get("product_id", "")), _on_result)


func _on_result(ok: bool, reason: String) -> void:
	busy = false
	if ok:
		SaveManager.data["full_unlocked"] = true
		SaveManager.save()
		changed.emit()
	else:
		failed.emit(reason)


## 결제 공급자: purchase/restore는 끝나면 done.call(ok, reason)을 부른다(비동기여도 됨).
class StoreProvider:
	extends RefCounted

	func price_text(_product_id: String) -> String:
		return ""

	func purchase(_product_id: String, done: Callable) -> void:
		done.call_deferred(false, "unavailable")

	func restore(_product_id: String, done: Callable) -> void:
		done.call_deferred(false, "unavailable")


## 가짜: 사면 바로 성공, 복원은 이미 산 기록이 있을 때만(PC·디버그 빌드에서 흐름 확인용).
class FakeProvider:
	extends StoreProvider

	var fail_next := ""   # 테스트용: 다음 구매를 이 이유로 실패

	func purchase(_product_id: String, done: Callable) -> void:
		if fail_next != "":
			var r := fail_next
			fail_next = ""
			done.call_deferred(false, r)
		else:
			done.call_deferred(true, "")

	func restore(_product_id: String, done: Callable) -> void:
		var owned := bool(SaveManager.data.get("full_unlocked", false))
		done.call_deferred(owned, "" if owned else "nothing_to_restore")


## 결제를 아직 못 하는 빌드(iOS 결제를 붙이기 전 모바일 릴리스): 늘 "지금은 결제를 할 수 없어요".
class UnavailableProvider:
	extends StoreProvider
