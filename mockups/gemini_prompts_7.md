# Gemini 프롬프트 7차 — 마당 2 "산속 서낭당" 판 화면 조각 (2026-11-25, 사용자: "마당 2 프롬프트 줘")

> 마당 1(gemini_prompts_6.md 뒤 대화)에서 잘 된 형식 그대로:
> - 입구: **게임 시점(앞에서 살짝 위)**, 오른쪽 담이 위로 멀어지고 뒤 문짝은 위·앞 문짝은 아래에 서서 왼쪽으로 활짝 열림, 안개 없음(게임이 그림), 초록 배경
> - 왼쪽 담: **반듯한 세로 띠**(비스듬한 담은 Gemini가 계속 실패), 왼쪽 가장자리에 담 머리, 오른쪽에 돌 면, 위아래 이어짐
> - 바닥: 위쪽 뒷담 띠는 왼쪽 담과 같은 재료, 가운데 비움, 장식은 가장자리만(뒷담 띠는 게임이 낮게 눌러 맞춤)
> 마당 2만의 것: 담 머리는 초가 대신 **넓적한 청석(판돌)**, 부적 대신 **오방색 천 조각**(서낭당 신목에 매는 천). 초록 배경을 지우므로 이끼·잎은 초록 대신 짙은 청록·남색으로.
> 공통: 해태 기준 그림(art_raw/_anchor/haetae.png) 첨부, 새 대화창. 저장 이름은 블록 위에.

## [입구] `gate_shrine` → `art_raw/bg/gate_shrine.png`
마당 1 입구 그림(art_raw/bg/gate_folk.png)도 같이 첨부하면 구도가 더 잘 맞음.
```
Match the art style of the attached reference images (ink line weight, brush variation, saturated palette, one step of shading). Use the SAME camera and composition as the second image (the wall and gate on the right, doors swung open toward the left), but redraw it as a mountain shrine gate as described below.

A tall vertical image (9:16, portrait) for a 2D lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.

IMPORTANT camera: we look at the scene from the FRONT and slightly above (about 20 degrees down), like the audience looking at a theater stage. NOT a top-down view, NOT a map.

The scene: the right-hand wall of a small clearing in front of a Korean mountain village shrine (seonangdang). The wall runs away from us, from the bottom of the image (near us) to the top of the image (far away), along the right side of the image: a rough wall of big uneven cool grey field stones, topped with a row of flat dark slate stones laid on top. We see its stone face and the flat stones on top.
In this wall is one wide gate made of two rough wooden doors of woven brushwood and thin logs, thrown wide open into the clearing (toward the LEFT):
- the far door stands upright near the TOP of the image, swung open toward the left, we see its tall face standing up,
- the near door stands upright near the BOTTOM of the image, swung open toward the left, we see its tall face standing up, bigger because it is closer.
Torn strips of five-colored cloth (red, blue, yellow, white, black) hang from both doors and flutter, ripped as if something burst through.
Between the two doors: the dark ground outside fading into shadow, nothing floating.
Lighting: the last cool dusk light on the doors, deep blue-purple shadow in the opening.
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background on the LEFT, where the clearing would be. No green anywhere on the wall or doors: any moss is dark blue-teal, not green. No ground on the left side, no cast shadow, no mist, no fog. Clean black ink outlines.
No characters, no creatures, no eyes, no text, no letters, no watermark. Not a Japanese torii, no rope, no paper streamers. Not resembling Plants vs. Zombies.
```

## [왼쪽 담] `wall_shrine` → `art_raw/ui/wall_shrine.png`
마당 1 왼쪽 담(art_raw/ui/wall_folk.png)도 같이 첨부.
```
Match the art style of the attached reference images (ink line weight, brush variation, saturated palette, one step of shading). Use the same layout as the second image (a straight vertical strip: a band along the left edge, stones on the right), but with the materials described below.

A tall vertical strip (about 1:7, tall and narrow) for a 2D lane-defense game, seen perfectly straight on, flat, no perspective.
From left to right: a narrow band (about one third of the width) of flat dark slate stones laid edge to edge, running straight down the whole LEFT edge, like the flat stone cap of a wall seen from the side; then the rest of the strip is a rough mountain wall face of big uneven cool grey field stones in irregular rows with dark gaps, with a little dark blue-teal moss in some gaps.
Three or four small intact strips of five-colored cloth (red, blue, yellow, white, black) are tied neatly around stones at different heights, as if protecting the clearing.
The stones must fill the whole strip from top to bottom, and the pattern must repeat vertically without a visible seam (the top edge continues the bottom edge).
No sky, no ground, no background outside the strip. No text, no letters, no watermark.
```

## [바닥] `floor_shrine` → `art_raw/bg/floor_shrine.png`
위 왼쪽 담 그림이 나오면 그것도 같이 첨부(뒷담 재료 맞추기).
```
Match the art style of the attached reference images (ink line weight, brush variation, saturated colors, one step of shading). The back wall must be the same stone wall with flat slate stones on top as the second image.

A very wide 20:9 background for a 2D lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
IMPORTANT camera: we look from the FRONT and slightly above (about 20 degrees down), like a theater stage. All horizontal lines are perfectly horizontal.

ONLY the top TENTH of the image: a very low, thin back wall of the clearing, seen straight on and running across the whole width: a row of flat dark slate stones on top, and under it only two rows of big uneven cool grey field stones, ending in a straight line at its foot, with a few small strips of five-colored cloth tied on it. The whole wall fits in the top tenth of the image. Nothing above it except a thin strip of dark night sky at the very top edge.
The other nine tenths: one wide, flat, calm clearing of packed mountain earth in soft grey-brown, very low contrast, the last cool dusk light on the left slowly turning deep blue-purple toward the right. Only very small, quiet details: a few tiny pebbles, a few fallen pine needles, a few small patches of dark blue-teal moss, mostly near the bottom edge. The middle of the clearing stays plain.
No stripes, no checkerboard, no grid, no paths, no lines, no grass lawn. Nothing standing in the clearing. No characters, no text, no watermark. Not resembling Plants vs. Zombies.
```
