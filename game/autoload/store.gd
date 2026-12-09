extends Node
## 체험판/전체판과 구매(2026-12-08 사용자: "이 방식으로 확정하고 1번부터 진행해줘" — 무료 다운로드 + 한 번 구매로 전체 열기).
## - 모바일 빌드는 체험판: 무료 마당(data/store.json free_yards)과 무료 도전 판만 할 수 있고, 나머지는 "전체 열기" 한 번 구매로.
##   PC·에디터·테스트 빌드는 전체판(내보내기 기능 태그 "trial"이면 PC에서도 체험판, "full"이면 모바일에서도 전체판).
## - 산 기록은 저장(full_unlocked)에 남기고, 스토어 구매 복원으로 되살린다.
## - 결제는 공급자(provider)에 맡긴다: iOS StoreKit 2(플러그인 godot-storekit2가 빌드에 들어 있으면 — 2026-12-09),
##   가짜(PC·디버그 빌드 — 바로 성공, 흐름 확인용), "결제 준비 중"(플러그인 없는 모바일 릴리스 — 못 삼).
## 판정(core)과 무관: 어느 판에 들어갈 수 있는지만 정한다.

signal changed                       # 전체판이 됨(구매·복원 성공)
signal failed(reason: String)        # "cancelled" | "unavailable" | "nothing_to_restore" | "pending" | "failed"

const DATA_PATH := "res://data/store.json"

var cfg: Dictionary = {}
var force_trial := false             # 테스트용: PC에서도 체험판처럼
const STOREKIT_CLASS := "GodotStoreKit2"   # iOS 플러그인(ios/plugins/godot-storekit2)이 등록하는 클래스

var provider: StoreProvider:
	set(p):
		if provider and provider.owned_changed.is_connected(_on_owned_changed):
			provider.owned_changed.disconnect(_on_owned_changed)
		provider = p
		if p:
			p.owned_changed.connect(_on_owned_changed)
var busy := false                    # 구매·복원 처리 중(버튼을 막는 데 씀)


func _ready() -> void:
	var d: Variant = DataLoader.load_json(DATA_PATH)
	cfg = d if d is Dictionary else {}
	var pid := str(cfg.get("product_id", ""))
	if ClassDB.class_exists(STOREKIT_CLASS):
		provider = StoreKitProvider.new(ClassDB.instantiate(STOREKIT_CLASS), pid)
	elif not OS.has_feature("mobile") or OS.is_debug_build():
		provider = FakeProvider.new()
	else:
		provider = UnavailableProvider.new()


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


## 사거나 되돌려진 것을 스토어가 따로 알려 줌(앱을 다시 깔았을 때·다른 기기에서 샀을 때·부모 승인 뒤·환불).
func _on_owned_changed(owned: bool) -> void:
	if owned == bool(SaveManager.data.get("full_unlocked", false)):
		return
	SaveManager.data["full_unlocked"] = owned
	SaveManager.save()
	if owned:
		busy = false
		changed.emit()


## 결제 공급자: purchase/restore는 끝나면 done.call(ok, reason)을 부른다(비동기여도 됨).
class StoreProvider:
	extends RefCounted

	signal owned_changed(owned: bool)   # 구매·복원 버튼과 상관없이 스토어가 알려 준 소유 상태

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


## iOS StoreKit 2(godot-storekit2 플러그인 — github.com/godot-sdk-integrations/godot-storekit2, MIT).
## kit은 플러그인 객체(GodotStoreKit2). 테스트는 같은 신호·함수를 가진 가짜 객체를 넣는다.
## - 켜질 때 상품 정보를 받아 현지 가격을 쓰고, 이미 산 상품이면 조용히 전체판으로(로그인 창 없음).
## - 사기: purchase_product → transaction_state_changed(PURCHASED/CANCELED/PENDING/FAILED). 부모 승인(PENDING)은 나중에 PURCHASED로 옴.
## - 복원: sync(애플 로그인을 물을 수 있음 — 버튼을 눌렀을 때만) → synchronized(error) → 상품 정보의 is_purchased.
## - 환불(REFUNDED)이면 산 기록을 지움.
class StoreKitProvider:
	extends StoreProvider

	const PURCHASED := 4   # 플러그인 TransactionState와 같음
	const RESTORED := 5
	const REFUNDED := 1
	const PENDING := 2
	const DEFERRED := 3
	const CANCELED := 7

	var kit: Object
	var product_id := ""
	var price := ""
	var _done := Callable()     # 지금 기다리는 구매·복원
	var _restoring := false

	func _init(p_kit: Object, p_product_id: String) -> void:
		kit = p_kit
		product_id = p_product_id
		kit.connect("transaction_state_changed", _on_transaction)
		kit.connect("product_info_received", _on_product_info)
		kit.connect("synchronized", _on_synchronized)
		kit.call("request_product_info", product_id)

	func price_text(_product_id: String) -> String:
		return price

	func purchase(_product_id: String, done: Callable) -> void:
		_done = done
		kit.call("purchase_product", product_id, 1)

	func restore(_product_id: String, done: Callable) -> void:
		_done = done
		_restoring = true
		kit.call("sync")

	func _finish(ok: bool, reason: String) -> void:
		_restoring = false
		if _done.is_valid():
			var d := _done
			_done = Callable()
			d.call(ok, reason)

	## 샀음: 기다리던 버튼이 있으면 그 결과로, 없으면(켤 때·부모 승인 뒤) 따로 알림.
	func _grant() -> void:
		if _done.is_valid():
			_finish(true, "")
		else:
			owned_changed.emit(true)

	func _on_transaction(t: Dictionary) -> void:
		var err := str(t.get("error", ""))
		if not t.has("product_id"):   # 상품을 못 찾음·네트워크 같은 오류 — 기다리던 구매만 실패
			_finish(false, "failed")
			return
		if str(t["product_id"]) != product_id:
			return
		match int(t.get("transaction_state", -1)):
			PURCHASED, RESTORED:
				if err == "":
					_grant()
				else:
					_finish(false, "failed")
			REFUNDED:
				owned_changed.emit(false)
			CANCELED:
				_finish(false, "cancelled")
			PENDING, DEFERRED:
				_finish(false, "pending")
			_:
				_finish(false, "failed")

	func _on_product_info(info: Dictionary) -> void:
		var err := str(info.get("error", ""))
		if err == "":
			price = str(info.get("localized_price", ""))
		if not _restoring:
			if err == "" and bool(info.get("is_purchased", false)) and not _done.is_valid():
				owned_changed.emit(true)   # 켤 때 이미 산 상품 — 조용히 되살림
			return
		if err != "":
			_finish(false, "failed")
		elif bool(info.get("is_purchased", false)):
			_grant()
		else:
			_finish(false, "nothing_to_restore")

	func _on_synchronized(error: String) -> void:
		if not _restoring:
			return
		if error != "":
			_finish(false, "failed")
		else:
			kit.call("request_product_info", product_id)
