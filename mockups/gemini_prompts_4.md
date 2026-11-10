# Gemini 프롬프트 4차 — UI 재질 (2026-11-10, 사용자: "눈에 보이는 ui, 그림 건물 배경 등 이러한 요소들이 좀 밋밋한느낌이야" → "진행해줘")

> 목적: 지금 모든 창·버튼·카드가 코드로 그린 단색 갈색 상자라 밋밋함 → 한지·단청·나무 같은 **한국적인 재질**을 입힌다.
> 받은 그림은 AI가 잘라서 "9칸 늘이기"(가운데만 늘어나고 모서리는 그대로)로 모든 크기의 창·버튼에 씀 → **모서리 장식은 네 귀퉁이에만, 가운데는 비워 둘 것.**
> 해태 기준 그림(`art_raw/_anchor/haetae.png`)을 첨부하고 **새 대화창**에서. 저장: `art_raw/ui/<이름>.png`
> 글자·워터마크가 들어가면 못 씀(UI라 글자를 위에 얹음).

## 뽑는 순서 (5장)
1. `panel_hanji` — 창 바탕(설정·결과·소개 카드·정보 창·도감 설명)
2. `card_frame` — 카드바의 수호물 카드 틀
3. `button_gold` — 주요 버튼(출진·다음 마당·계속하기)
4. `bar_wood` — 위쪽 카드바 바탕 띠
5. `wall_stone` — 왼쪽 담장(지금은 코드로 그린 돌담)

---

## [창 바탕] `panel_hanji`
```
Match the line style and colors of the attached reference image (ink line weight, warm saturated traditional Korean palette, one step of shading), but draw a flat UI panel, not a character.

A square flat UI panel for a 2D mobile game, seen perfectly straight on, filling the whole image edge to edge, high resolution.
Material: warm cream Korean hanji paper with a soft, subtle fiber texture, very low contrast so text can be written on it later.
Border: a thin dark-brown ink outline all around, and inside it a narrow band (about 6 percent of the width) of a simple traditional Korean dancheong pattern in red, jade green and gold, running straight along all four sides.
Corners: in each of the four corners, one small identical decorative motif (a simple cloud or lotus scroll in red and gold), the same in all four corners.
The center (about 80 percent of the panel) must be plain hanji paper with nothing on it.
Flat, no perspective, no shadow outside the panel, no frame drawn around the image, no background outside the panel.
No text, no letters, no symbols that look like writing, no watermark.
```

## [카드 틀] `card_frame`
```
Match the line style and colors of the attached reference image (ink line weight, warm saturated traditional Korean palette, one step of shading), but draw a flat UI frame, not a character.

A vertical rectangular card frame for a 2D mobile game (taller than wide, about 3:4), seen perfectly straight on, filling the whole image, high resolution.
Material: a frame of dark polished wood with a thin gold inlay line along the inside edge, like a small traditional Korean wooden tablet. The four corners have small gold metal corner caps (simple shapes, identical on all four corners).
The inside area (about 80 percent) is a flat, plain, slightly darker wood panel with nothing on it (a character picture will be placed there later).
Flat, no perspective, no shadow outside the frame, no background outside the frame.
No text, no letters, no symbols, no watermark.
```

## [버튼] `button_gold`
```
Match the line style and colors of the attached reference image (ink line weight, warm saturated traditional Korean palette, one step of shading), but draw a flat UI button, not a character.

A wide horizontal button for a 2D mobile game (about 3:1), seen perfectly straight on, filling the whole image, high resolution.
Shape: a rounded rectangle like a smooth golden-yellow lacquered wooden plaque, with a thick dark-brown ink outline, a soft lighter highlight band along the top edge and one step of darker shade along the bottom edge.
Small identical decorative red-and-gold cloud motifs only at the far left and far right ends. The middle part is plain golden yellow with nothing on it (text will be placed there later).
Flat, no perspective, no drop shadow, no background outside the button.
No text, no letters, no symbols, no watermark.
```

## [카드바 띠] `bar_wood`
```
Match the line style and colors of the attached reference image (ink line weight, warm saturated traditional Korean palette, one step of shading), but draw a flat UI strip, not a character.

A very wide horizontal strip (about 8:1) for the top bar of a 2D mobile game, seen perfectly straight on, filling the whole image, high resolution.
Material: dark brown wooden beam of a traditional Korean house (like the beam under the eaves), with a narrow dancheong pattern band in red, jade green and gold along the bottom edge only.
The pattern must repeat evenly from left to right so the strip can be tiled side by side without a visible seam. The upper 80 percent is plain dark wood with soft grain, low contrast.
Flat, no perspective, no shadow, no background outside the strip.
No text, no letters, no symbols, no watermark.
```

## [담장] `wall_stone`
```
Match the art style of the attached reference image (ink line weight, brush variation, saturated colors, one step of shading), but draw a background element with no characters.

A tall vertical strip (about 1:7, tall and narrow) showing a traditional Korean dry-stone wall (doldam) seen perfectly straight on from the side of the yard: rounded field stones of varied sizes stacked in irregular rows with dark mortar gaps, warm grey-beige stones, and a golden rice-straw thatch cap along the very top.
The stones must fill the whole strip from top to bottom and side to side, and the pattern should be able to repeat vertically without a visible seam.
Flat, straight-on, no perspective, no sky, no ground, no background outside the wall.
No text, no letters, no watermark.
```
