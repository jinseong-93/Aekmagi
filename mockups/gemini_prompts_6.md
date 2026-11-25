# Gemini 프롬프트 6차 — 판 화면 배경을 조각으로 (2026-11-25, 사용자: "위쪽 풍경대신에 왼쪽과 오른쪽 으로 구분하는거지" → 시안 → "이 방향으로 가자, 프롬프트 줘 마당 하나씩")

> 판 화면만 바뀐다. 첫 화면·마당 고르기·출진 준비는 지금 통그림(yard_folk·shrine·palace)을 그대로 쓴다.
> 마당은 **오른쪽 입구**(잡귀가 나오는 곳)와 **왼쪽 담장**으로 구분하고, 위쪽은 카드바 밑으로 낮은 뒷담 띠만 얇게.
> 조각 3종(마당마다):
> - `gate_<마당>` 오른쪽 입구 — 세로로 긴 그림, **초록 배경**(배경을 지워 바닥 위에 세움). 안개는 게임이 그리므로 그림엔 안개 없이.
> - `wall_<마당>` 왼쪽 담장 — 세로로 아주 긴 띠, 위아래가 이어져 되풀이됨(4차 `wall_stone`과 같은 방식).
> - `floor_<마당>` 바닥 + 위쪽 뒷담 띠 — 아주 넓은 20:9 한 장. 가운데는 은은하게, 장식은 가장자리에만.
> 마당 1 담장은 지금 `wall_stone`(초가 돌담)을 그대로 쓴다 → 마당 1은 2장, 2·3은 3장씩 = 8장.
> 공통: 해태 기준 그림(`art_raw/_anchor/haetae.png`) 첨부, 새 대화창. 저장 `art_raw/bg/<이름>.png`(담장은 `art_raw/ui/<이름>.png`).
> 금지 공통: 줄무늬·바둑판·잔디 줄(Plants vs. Zombies 잔디처럼 보임), 가이드 선, 글자, 워터마크, 일본·중국풍.

---

# 마당 1 "해질녘 마당" (민속촌, 해 질 녘)

## [입구] `gate_folk` → `art_raw/bg/gate_folk.png`
```
Match the art style of the attached reference image (ink line weight, brush variation, warm saturated palette, one step of shading), but draw a background object with no characters.

A tall vertical image (2:3, portrait) for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
The object: the big front gate of a Korean folk village house, seen perfectly straight on from the front, like a theater set piece: two thick, slightly crooked wooden posts, a small thatched rice-straw roof on top with a rounded, shaggy edge, and old weathered wooden double doors standing half open, with a dark gap between them. A twisted straw rope hangs across the top of the posts with a few old yellow paper charms tied to it. On each side of the gate a short piece of low dry-stone wall with a straw cap.
The gate fills the full height of the image and most of its width; the bottom of the posts and walls touches the bottom edge of the image.
Lighting: warm dusk light from the left, the right side and the dark door gap in cool purple shadow.
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background everywhere around the gate. No green anywhere on the gate. No sky, no ground, no floor, no cast shadow, no mist, no fog, no glow. Clean, closed black ink outline around the whole object.
No characters, no people, no animals, no text, no letters, no watermark. Not Japanese style (no torii). Not resembling Plants vs. Zombies.
```

## [바닥] `floor_folk` → `art_raw/bg/floor_folk.png`
```
Match the art style of the attached reference image (ink line weight, brush variation, saturated colors, one step of shading), but draw a background with no characters at all.

A very wide 20:9 background for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
IMPORTANT camera: a flat, straight-on front view, almost no perspective. All horizontal lines are perfectly horizontal.

Top fifth of the image: only the bottom part of a low back wall of a Korean folk village yard, seen straight on and running across the whole width: the lower rows of a dry-stone wall with a narrow strip of packed earth at its foot, a few tufts of grass and two or three small brown onggi jars standing against the wall. No roofs, no trees, no sky, no buildings above it; the wall is cut off by the top edge of the image.
The lower four fifths: one wide, flat, calm yard of packed warm earth in soft sandy beige, very low contrast, with a gentle warm dusk light on the left slowly turning a little cooler and purple toward the right. Only very small, quiet details: a few tiny pebbles, a few fallen persimmon leaves, a little dry straw, mostly near the bottom edge and the left and right edges. The middle of the yard stays plain.
No stripes, no checkerboard, no grid, no paths, no lines, no tiles, no grass lawn. Nothing standing in the yard. No characters, no text, no watermark. Not resembling Plants vs. Zombies.
```

---

# 마당 2 "산속 서낭당" (산 고갯마루, 해 질 녘 → 밤)

## [입구] `gate_shrine` → `art_raw/bg/gate_shrine.png`
```
Match the art style of the attached reference image (ink line weight, brush variation, saturated palette, one step of shading), but draw a background object with no characters.

A tall vertical image (2:3, portrait) for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
The object: the entrance of a mountain path at a Korean village guardian shrine (seonangdang), seen straight on like a theater set piece: on the left a large mound of piled grey field stones (stone cairn), and next to it an old sacred tree with a thick twisted trunk whose low branches are tied with many fluttering strips of five-colored cloth (red, blue, yellow, white, black). To the right of the tree, a dark gap between two crooked pine trunks where a narrow mountain path disappears into darkness.
The whole group fills the full height of the image and most of its width; the bottom of the stones and trunks touches the bottom edge of the image.
Lighting: the last warm dusk light on the left, cool blue-purple shadow on the right and in the path gap.
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background everywhere around the object. No green leaves anywhere: draw the pine needles in a dark blue-teal, not green. No sky, no ground, no floor, no cast shadow, no mist, no fog, no glow. Clean, closed black ink outline around the whole object.
No characters, no people, no animals, no text, no letters, no watermark. Not Japanese style (no torii, no Japanese shrine, no shimenawa). Not resembling Plants vs. Zombies.
```

## [담장] `wall_shrine` → `art_raw/ui/wall_shrine.png`
```
Match the art style of the attached reference image (ink line weight, brush variation, saturated colors, one step of shading), but draw a background element with no characters.

A tall vertical strip (about 1:7, tall and narrow) showing a rough mountain stone wall seen perfectly straight on: big, uneven, cool grey field stones of varied sizes piled in irregular rows with dark gaps, small patches of dark moss between the stones, and here and there a short strip of faded five-colored cloth (red, blue, yellow) tied around a stone.
The stones must fill the whole strip from top to bottom and side to side, and the pattern should be able to repeat vertically without a visible seam.
Flat, straight-on, no perspective, no sky, no ground, no background outside the wall.
No text, no letters, no watermark.
```

## [바닥] `floor_shrine` → `art_raw/bg/floor_shrine.png`
```
Match the art style of the attached reference image (ink line weight, brush variation, saturated colors, one step of shading), but draw a background with no characters at all.

A very wide 20:9 background for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
IMPORTANT camera: a flat, straight-on front view, almost no perspective. All horizontal lines are perfectly horizontal.

Top fifth of the image: only the foot of a low mountain slope behind the clearing, seen straight on and running across the whole width: a low bank of earth and grey stones with a few pine roots, small ferns and fallen pine needles. No trees, no sky, no mountains above it; the bank is cut off by the top edge of the image.
The lower four fifths: one wide, flat, calm clearing of packed mountain earth in soft grey-brown with a faint hint of moss green, very low contrast, with the last warm dusk light on the left slowly turning cool blue-purple toward the right. Only very small, quiet details: a few tiny pebbles, fallen pine needles, a few small patches of moss, mostly near the bottom edge and the left and right edges. The middle of the clearing stays plain.
No stripes, no checkerboard, no grid, no paths, no lines, no grass lawn. Nothing standing in the clearing. No characters, no text, no watermark. Not resembling Plants vs. Zombies.
```

---

# 마당 3 "밤의 궁궐" (궁궐 앞마당, 보름달 밤)

## [입구] `gate_palace` → `art_raw/bg/gate_palace.png`
```
Match the art style of the attached reference image (ink line weight, brush variation, saturated palette, one step of shading), but draw a background object with no characters.

A tall vertical image (2:3, portrait) for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
The object: a Joseon-dynasty Korean royal palace side gate, seen perfectly straight on like a theater set piece: thick red wooden pillars, red wooden double doors standing half open with a dark gap between them, a curved tiled roof on top with dancheong patterns in red, green and blue under the eaves, and on each side a short piece of palace wall (grey stone base, plaster, tiled top).
The gate fills the full height of the image and most of its width; the bottom of the pillars and walls touches the bottom edge of the image.
Lighting: night, pale moonlight from the left, cool blue-purple shadow on the right and in the door gap.
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background everywhere around the gate. Draw the green dancheong parts in a dark jade/teal, not bright green. No sky, no ground, no floor, no cast shadow, no mist, no fog, no glow. Clean, closed black ink outline around the whole object.
No characters, no people, no animals, no text, no letters, no signboards, no watermark. Not Chinese or Japanese style (no Forbidden City, no torii). Not resembling Plants vs. Zombies.
```

## [담장] `wall_palace` → `art_raw/ui/wall_palace.png`
```
Match the art style of the attached reference image (ink line weight, brush variation, saturated colors, one step of shading), but draw a background element with no characters.

A tall vertical strip (about 1:7, tall and narrow) showing a Korean royal palace flower wall (kkotdam) seen perfectly straight on: neat rows of warm red-brown bricks with light grey mortar, and every so often a simple round or square decorative tile pattern set into the bricks (a plain circle, a simple flower, a simple lattice), in pale cream and grey.
The bricks must fill the whole strip from top to bottom and side to side, and the pattern should be able to repeat vertically without a visible seam.
Flat, straight-on, no perspective, no sky, no ground, no background outside the wall.
No text, no letters, no Chinese characters in the tiles, no watermark.
```

## [바닥] `floor_palace` → `art_raw/bg/floor_palace.png`
```
Match the art style of the attached reference image (ink line weight, brush variation, saturated colors, one step of shading), but draw a background with no characters at all.

A very wide 20:9 background for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
IMPORTANT camera: a flat, straight-on front view, almost no perspective. All horizontal lines are perfectly horizontal.

Top fifth of the image: only the bottom part of a palace corridor building behind the courtyard, seen straight on and running across the whole width: a low grey stone platform (stylobate) with the bottoms of red pillars and a plastered wall above it, and two or three small round bronze water vessels (deumeu) standing on the courtyard in front of it. No roofs, no sky, no mountains; the building is cut off by the top edge of the image.
The lower four fifths: one wide, flat, calm courtyard of large, irregular, rough granite paving stones in a medium-dark cool grey-blue, with very faint, uneven seams that do not form a grid, very low contrast. Pale moonlight on the left, slowly turning cool blue-purple toward the right. Only very small, quiet details: a few tiny pebbles and a few fallen leaves, mostly near the bottom edge and the left and right edges. The middle of the courtyard stays plain.
No stripes, no checkerboard, no regular grid, no paths, no lines. Nothing standing in the courtyard except the small vessels at the very top. No characters, no text, no watermark. Not resembling Plants vs. Zombies.
```
