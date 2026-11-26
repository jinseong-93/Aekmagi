# Gemini 프롬프트 8차 — 마당 3 "밤의 궁궐" 판 화면 조각 (2026-11-26, 사용자: "마당 3 판 화면 프롬프트 줘")

> 마당 1·2(gemini_prompts_6.md 뒤 대화, gemini_prompts_7.md)에서 잘 된 형식 그대로:
> - 입구: **게임 시점(앞에서 살짝 위)**, 오른쪽 담이 위로 멀어지고 뒤 문짝은 위·앞 문짝은 아래에 서서 왼쪽으로 활짝 열림, 안개 없음(게임이 그림), 초록 배경
> - 왼쪽 담: **반듯한 세로 띠**, 왼쪽 가장자리에 담 머리, 오른쪽에 담 면, 위아래 이어짐
> - 바닥: 위쪽 뒷담 띠는 왼쪽 담과 같은 재료, 가운데 비움, 장식은 가장자리만(뒷담 띠는 게임이 낮게 눌러 맞춤)
> 마당 3만의 것: 담은 **궁궐 꽃담**(붉은 벽돌 + 무늬 기와 조각), 담 머리는 **검은 기와 지붕 마루**, 문은 **붉은 궁궐 문짝**(쇠못·문고리), 부적은 마당 1처럼 노란 부적(글자 없이 붉은 소용돌이) — 오른쪽 문은 찢어짐, 왼쪽 담은 멀쩡함. 보름달 밤.
> 단청의 초록은 초록 배경과 함께 지워지므로 짙은 청록·남색으로.
> 공통: 해태 기준 그림(art_raw/_anchor/haetae.png) 첨부, 새 대화창. 저장 이름은 블록 위에.

## [입구] `gate_palace` → `art_raw/bg/gate_palace.png`
마당 1 입구 그림(art_raw/bg/gate_folk.png)도 같이 첨부.
```
Match the art style of the attached reference images (ink line weight, brush variation, saturated palette, one step of shading). Use the SAME camera and composition as the second image (the wall and gate on the right, doors swung open toward the left), but redraw it as a royal palace gate as described below.

A tall vertical image (9:16, portrait) for a 2D lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.

IMPORTANT camera: we look at the scene from the FRONT and slightly above (about 20 degrees down), like the audience looking at a theater stage. NOT a top-down view, NOT a map.

The scene: the right-hand wall of the front courtyard of a Joseon-dynasty Korean royal palace, at night under a full moon. The wall runs away from us, from the bottom of the image (near us) to the top of the image (far away), along the right side of the image: a palace wall of warm red-brown bricks with a grey stone base, topped with a dark grey curved roof-tile ridge. We see its brick face and the tiles on top.
In this wall is one wide gate with two tall red-lacquered wooden doors with rows of round bronze studs and big round ring handles, thrown wide open into the courtyard (toward the LEFT):
- the far door stands upright near the TOP of the image, swung open toward the left, we see its tall red face standing up,
- the near door stands upright near the BOTTOM of the image, swung open toward the left, we see its tall red face standing up, bigger because it is closer.
A few torn yellow Korean paper talismans with simple red swirl patterns (no letters) hang ripped on both doors, as if a seal was just broken.
Between the two doors: the dark stone-paved ground outside fading into deep shadow, nothing floating.
Lighting: pale cool moonlight on the doors, deep blue-purple shadow in the opening.
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background on the LEFT, where the courtyard would be. No green anywhere on the wall or doors: any dancheong color that would be green is dark jade-teal instead. No ground on the left side, no cast shadow, no mist, no fog. Clean black ink outlines.
No characters, no creatures, no eyes, no text, no letters, no signboards, no watermark. Not Chinese or Japanese style (no Forbidden City, no torii). Not resembling Plants vs. Zombies.
```

## [왼쪽 담] `wall_palace` → `art_raw/ui/wall_palace.png`
마당 1 왼쪽 담(art_raw/ui/wall_folk.png)도 같이 첨부.
```
Match the art style of the attached reference images (ink line weight, brush variation, saturated palette, one step of shading). Use the same layout as the second image (a straight vertical strip: a band along the left edge, wall face on the right), but with the materials described below.

A tall vertical strip (about 1:7, tall and narrow) for a 2D lane-defense game, seen perfectly straight on, flat, no perspective.
From left to right: a narrow band (about one third of the width) of dark grey curved Korean roof tiles in a neat row, running straight down the whole LEFT edge, like the tiled ridge on top of a palace wall seen from the side; then the rest of the strip is a Korean royal palace flower wall (kkotdam) face: neat rows of warm red-brown bricks with light grey mortar, and every so often a simple round or square decorative tile set into the bricks (a plain circle, a simple flower, a simple lattice) in pale cream and grey.
Three or four intact yellow Korean paper talismans with simple red swirl patterns (no letters) are neatly pasted on the bricks at different heights, as if protecting the courtyard.
The tiles and bricks must fill the whole strip from top to bottom, and the pattern must repeat vertically without a visible seam (the top edge continues the bottom edge).
No sky, no ground, no background outside the strip. No text, no letters, no Chinese characters in the tiles, no watermark.
```

## [바닥] `floor_palace` → `art_raw/bg/floor_palace.png`
위 왼쪽 담 그림이 나오면 그것도 같이 첨부(뒷담 재료 맞추기).
```
Match the art style of the attached reference images (ink line weight, brush variation, saturated colors, one step of shading). The back wall must be the same palace flower wall with a dark tiled ridge on top as the second image.

A very wide 20:9 background for a 2D lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
IMPORTANT camera: we look from the FRONT and slightly above (about 20 degrees down), like a theater stage. All horizontal lines are perfectly horizontal.

ONLY the top TENTH of the image: a very low, thin back wall of the palace courtyard, seen straight on and running across the whole width: a dark grey curved roof-tile ridge on top, and under it only a few rows of warm red-brown bricks with a few small round decorative tiles and a few small intact yellow talismans, ending in a straight line at its grey stone foot. The whole wall fits in the top tenth of the image. Nothing above it except a thin strip of dark night sky at the very top edge.
The other nine tenths: one wide, flat, calm courtyard of large, irregular, rough granite paving stones (bakseok) in a medium-dark cool grey-blue, with very faint, uneven seams that do NOT form a regular grid, very low contrast. Pale moonlight on the left slowly turning cool blue-purple toward the right. Only very small, quiet details: a few tiny pebbles and a few fallen leaves, mostly near the bottom edge. The middle of the courtyard stays plain.
No stripes, no checkerboard, no regular grid, no paths, no lines. Nothing standing in the courtyard. No characters, no text, no watermark. Not resembling Plants vs. Zombies.
```
