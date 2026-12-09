extends GutTest
## QA: storekit_purchase_restore — iOS StoreKit 2 플러그인(godot-storekit2)과 같은 신호를 내는 가짜 객체로
## 켤 때 가격·이미 산 상품 되살림, 사기(성공·취소·부모 승인 대기·오류), 복원(있음·없음·로그인 실패), 환불을 확인한다.
## 실제 결제·애플 로그인 창은 아이폰에서 사람이 확인한다. (2026-12-09)

const TEST_SAVE := "user://test_storekit_save.json"
const PID := "aekmagi.full_unlock"
const PURCHASED := 4
const REFUNDED := 1
const PENDING := 2
const CANCELED := 7
var _orig_path := ""
var _orig_provider: RefCounted
var kit: FakeKit
var changed := 0
var reasons := []


## 플러그인 GodotStoreKit2 흉내: 결과는 call_deferred로 신호(플러그인과 같음).
class FakeKit:
	extends RefCounted

	signal transaction_state_changed(transaction: Dictionary)
	signal product_info_received(info: Dictionary)
	signal synchronized(error: String)

	var owned := false            # 애플 계정에 산 기록이 있는지
	var next_purchase := PURCHASED
	var purchase_error := ""      # 상품을 못 찾음 같은 오류(product_id 없음)
	var sync_error := ""
	var calls := []

	func request_product_info(pid: String) -> Signal:
		calls.append("info")
		emit_signal.call_deferred("product_info_received", {"error": "", "product_id": pid,
			"is_purchased": owned, "localized_price": "₩3,300"})
		return product_info_received

	func purchase_product(pid: String, _q: int) -> Signal:
		calls.append("purchase")
		if purchase_error != "":
			emit_signal.call_deferred("transaction_state_changed", {"error": purchase_error})
		else:
			if next_purchase == PURCHASED:
				owned = true
			emit_signal.call_deferred("transaction_state_changed", {"error": "", "product_id": pid,
				"transaction_state": next_purchase})
		return transaction_state_changed

	func sync() -> Signal:
		calls.append("sync")
		emit_signal.call_deferred("synchronized", sync_error)
		return synchronized


func before_each() -> void:
	_orig_path = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE
	_remove_save()
	SaveManager.load_save()
	_orig_provider = Store.provider
	Store.force_trial = true
	Store.busy = false
	changed = 0
	reasons = []
	Store.changed.connect(_on_changed)
	Store.failed.connect(_on_failed)
	kit = FakeKit.new()


func after_each() -> void:
	Store.changed.disconnect(_on_changed)
	Store.failed.disconnect(_on_failed)
	Store.provider = _orig_provider
	Store.force_trial = false
	Store.busy = false
	_remove_save()
	SaveManager.save_path = _orig_path
	SaveManager.load_save()


func _on_changed() -> void:
	changed += 1


func _on_failed(r: String) -> void:
	reasons.append(r)


func _remove_save() -> void:
	if FileAccess.file_exists(TEST_SAVE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))


func _start() -> void:
	Store.provider = Store.StoreKitProvider.new(kit, PID)
	await wait_process_frames(2)


func test_start_reads_price_and_silently_restores() -> void:
	await _start()
	assert_eq(kit.calls, ["info"], "켤 때 상품 정보만 물음(로그인 창이 뜨는 sync는 안 부름)")
	assert_eq(Store.price_text(), "₩3,300", "스토어 현지 가격")
	assert_false(Store.is_full(), "산 적 없으면 체험판")
	kit.owned = true
	await _start()
	assert_true(Store.is_full(), "다시 깐 앱도 산 상품이면 켤 때 전체판")
	assert_eq(changed, 1)
	assert_true(SaveManager.data.get("full_unlocked", false), "저장")


func test_purchase_success_and_failures() -> void:
	await _start()
	kit.next_purchase = CANCELED
	Store.purchase()
	await wait_process_frames(2)
	kit.next_purchase = PENDING
	Store.purchase()
	await wait_process_frames(2)
	kit.purchase_error = "Product not found"
	Store.purchase()
	await wait_process_frames(2)
	assert_eq(reasons, ["cancelled", "pending", "failed"])
	assert_false(Store.is_full())
	assert_false(Store.busy, "실패하면 버튼이 다시 눌림")
	kit.purchase_error = ""
	kit.next_purchase = PURCHASED
	Store.purchase()
	assert_true(Store.busy)
	await wait_process_frames(2)
	assert_true(Store.is_full())
	assert_eq(changed, 1, "전체판 알림은 한 번")
	assert_false(Store.busy)
	for r in reasons:
		assert_true(DataDB.layout["store"]["fail"].has(r), "실패 글이 있음: %s" % r)


func test_approved_later_unlocks() -> void:
	await _start()
	kit.next_purchase = PENDING
	Store.purchase()
	await wait_process_frames(2)
	assert_false(Store.is_full())
	# 부모가 승인 → 스토어가 따로 알려 줌
	kit.transaction_state_changed.emit({"error": "", "product_id": PID, "transaction_state": PURCHASED})
	assert_true(Store.is_full(), "승인 뒤 전체판")
	assert_eq(changed, 1)
	kit.transaction_state_changed.emit({"error": "", "product_id": "other.item", "transaction_state": REFUNDED})
	assert_true(Store.is_full(), "다른 상품 소식은 무시")


func test_restore() -> void:
	await _start()
	Store.restore()
	await wait_process_frames(3)
	assert_eq(reasons, ["nothing_to_restore"], "산 적 없으면 복원할 것 없음")
	kit.sync_error = "User cancelled"
	Store.restore()
	await wait_process_frames(3)
	assert_eq(reasons, ["nothing_to_restore", "failed"], "애플 로그인 취소")
	kit.sync_error = ""
	kit.owned = true   # 다른 기기에서 산 것
	Store.restore()
	await wait_process_frames(3)
	assert_true(Store.is_full())
	assert_eq(changed, 1)
	assert_false(Store.busy)
	assert_eq(kit.calls.count("sync"), 3, "복원은 버튼을 누를 때만 sync")


func test_refund_removes_unlock() -> void:
	kit.owned = true
	await _start()
	assert_true(Store.is_full())
	kit.transaction_state_changed.emit({"error": "", "product_id": PID, "transaction_state": REFUNDED})
	assert_false(Store.is_full(), "환불하면 체험판으로")
	SaveManager.load_save()
	assert_false(Store.is_full(), "저장에도")


func test_plugin_selected_when_present() -> void:
	# 이 컴퓨터엔 플러그인이 없으니 가짜 결제 — iOS 빌드에서 GodotStoreKit2가 있으면 StoreKitProvider
	assert_false(ClassDB.class_exists(Store.STOREKIT_CLASS))
	assert_true(_orig_provider is Store.FakeProvider, "PC·에디터는 가짜 결제")
	var cfg := ConfigFile.new()
	assert_eq(cfg.load("res://export_presets.cfg"), OK)
	assert_eq(cfg.get_value("preset.0", "platform"), "iOS")
	assert_true(cfg.get_value("preset.0.options", "plugins/godot-storekit2", false), "iOS 내보내기에 플러그인 켜짐")
