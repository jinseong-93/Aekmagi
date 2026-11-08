class_name Haptics
extends RefCounted
## 햅틱(진동): 중요·클라이맥스 사건에만(guides/juice-review.md). 모바일에서만 울리고 PC에선 아무것도 안 함.
## 길이는 data/layout.json "haptic_ms"에서.


static func buzz(event: String, layout: Dictionary) -> void:
	var ms: int = int(layout.get("haptic_ms", {}).get(event, 0))
	if ms > 0 and OS.has_feature("mobile") and enabled():
		Input.vibrate_handheld(ms)


## 설정에서 진동을 껐으면 false.
static func enabled() -> bool:
	return SaveManager.get_setting("haptics")
