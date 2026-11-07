# Gemini 프롬프트 2차 블록 — 게임에 넣을 그림 한 장씩

> guides/art.md·DESIGN.md가 말하는 "2차 블록"이 이 파일이다. (gemini_prompts.md는 테마 비교용 목업 프롬프트이고 픽셀 아트 기준이라 여기서는 쓰지 않는다.)
> 쓰는 법: **[스타일 블록] + [캐릭터 블록]** 을 이어 붙여 한 번에 넣는다. 스타일 블록은 매번 글자 하나 바꾸지 않고 똑같이 쓴다.

## 순서
1. **기준 그림(해태)부터.** [스타일 블록] + [해태]로 4~8장 뽑고 가장 마음에 드는 1장을 고른다.
   - 고른 그림을 `art_raw/_anchor/haetae.png` 와 `art_raw/chars/haetae.png` 두 곳에 저장한다.
2. **나머지는 기준 그림을 첨부해서.** Gemini에 `art_raw/_anchor/haetae.png`를 이미지로 첨부하고, 프롬프트 맨 앞에 [기준 그림 문장]을 붙인다.
   - 저장 이름은 게임 데이터 id와 같게: `art_raw/chars/talisman_stand.png`, `art_raw/chars/egg_ghost.png`
   - 배경은 `art_raw/bg/yard.png`
3. 저장소 루트에서 `python3 tools/import_art.py` → `tools/out/contact_sheet.png`를 열어 확인한다.
   - "확인 필요"가 뜨면 이유를 읽고 다시 뽑거나 옵션을 준다(아래 "결과가 아쉬울 때").

## 배경색 규칙 (배경 제거가 깔끔해지도록)
- 흰색이 많은 캐릭터(달걀귀신) → **초록 배경**: `{BG}` = `pure chroma-key green (#00FF00)`
- 초록이 들어간 캐릭터(해태 갈기) → **흰 배경**: `{BG}` = `pure white (#FFFFFF)`
- 그 밖에는 흰 배경.

---

## [스타일 블록]

```
A single character illustration for a 2D mobile game.
Style: cute cartoon illustration with the flavor of Korean folk painting (minhwa). Bold black ink outlines with natural brush-stroke thickness variation, and the outline is closed all the way around the character. Flat colors from the traditional Korean dancheong / obangsaek palette (red, blue, yellow, white, black, with jade green), exactly one step of cel shadow, and a subtle warm rim light. Big head, chunky and cute proportions (about two heads tall), a clear and distinctive silhouette.
Full body: the whole character is visible with empty space on all four sides; nothing is cropped. The feet (or base) rest at the bottom of the character.
Camera: side view from slightly above (about 20 degrees).
Background: a plain, perfectly flat {BG} background. No floor, no cast shadow, no scenery, no gradient, no vignette.
No text, no letters, no symbols that read as writing, no watermark, no border, no frame.
Not pixel art, not 3D render, not photorealistic, not anime, not Japanese yokai style. An original design that does not resemble Plants vs. Zombies.
```

## [기준 그림 문장] — 해태 다음부터 맨 앞에 붙인다

```
Match the art style of the attached reference image exactly: the same ink line weight, the same color palette and saturation, the same single-step shading, the same head-to-body proportions and the same level of detail. Draw a different character, not the reference character.
```

---

## [해태] — 기준 그림 (`{BG}` = 흰 배경) — 2026-11-07 다듬은 판
> 이 블록은 [스타일 블록] 없이 단독으로 쓴다(스타일 문장이 안에 들어 있음).
> 시도 기록: ① 귀여운 크림색 사자 — 해태 특징 부족 ② 전통 석상풍(참고) — 차가운 색·작은 얼굴·잔무늬라 게임에 부적합 ③ 노랑+소용돌이 — 방향 좋음, 무늬가 많고 뿔이 유니콘 같음 → 아래로 다듬음.
> `{HORN}`은 둘 중 하나로 각각 뽑아 비교: 작은 뿔 `a single small, short, rounded horn on top of the head, like a little bump (not long, not pointed, not unicorn-like).` / 뿔 없음 `no horn on the head.`

```
A single character illustration for a 2D mobile lane-defense game. The character will be shown very small in the game (about 140 pixels tall), so it must read clearly at that size.
Style: cute cartoon illustration with the flavor of Korean folk painting (minhwa). Bold black ink outlines with visible brush-stroke thick-and-thin variation, the outline closed all the way around the character. Flat saturated colors from the traditional Korean obangsaek palette, exactly one step of cel shadow, a subtle warm rim light. Big head (about one third of the total height), chunky and cute proportions, a simple bold silhouette.
Full body: the whole character is visible with wide empty space on all four sides; nothing is cropped.
Camera: side view, three-quarter profile, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no pedestal, no cast shadow, no scenery.
No text, no letters, no watermark, no frame. Not pixel art, not 3D, not photorealistic, not anime, not Japanese komainu, not a Chinese foo dog, not a unicorn. An original design that does not resemble Plants vs. Zombies.

Character: a haetae, the traditional Korean guardian beast (like the Gwanghwamun haetae statue), redesigned as a cute little guardian.
Keep these traditional features, but few and large (simplify; fewer patterns rather than more):
- a curly mane made of about six big spiral swirls in red and jade green,
- three or four big rounded scales on the chest and back,
- one round gold bell hanging at the chest,
- one simple flame-and-cloud swirl on each leg,
- {HORN}
Colors: warm palette only — golden-yellow body with a cream belly and muzzle, red and jade-green swirls, gold bell. Large calm areas of flat color between the patterns.
Pose: sitting upright on its haunches like a guardian statue, body turned toward the RIGHT in profile, head facing RIGHT, chest out.
Expression: brave and dependable, determined eyebrows, a small confident smile with mouth closed or slightly open showing two tiny fangs. Not smug, not scary.
```

### 게임용으로 다듬는 원칙 (다른 캐릭터에도 적용)
- 전통 특징(정체성)은 가져오되 **적고 크게**: 140px에서 잔무늬는 뭉개진다.
- 머리는 키의 1/3, 얼굴이 읽혀야 한다.
- 수호물은 따뜻한 색만, 잡귀는 차갑고 흐린 색만.
- 수호물은 오른쪽, 잡귀는 왼쪽을 향한 옆모습(3/4).
- 받침대·바닥·그림자 없음(칸이 바닥).

## [부적 걸개] `talisman_stand` — 해태 그림 첨부 (`{BG}` = 흰 배경)
> 시도 기록: ① 붉은 쌍기둥+가로대+기와 — 그림체는 맞지만 도리이(일본 신사 문) 실루엣, 얼굴이 작게 안 보임, 부적 무늬가 글자처럼 보임 → 기둥 하나+금줄+큰 얼굴로 변경.
> ② 기둥 하나+금줄+얼굴 — 얼굴이 정면이라 방향이 안 맞고, "얼굴 있는 나무 기둥"은 장승과 겹침 → 얼굴 없이, 꼭대기에 오른쪽을 보는 솟대 새(사용자: "오른쪽을 보고 있어야 하던가 표정이 없던가").
> 2026-11-07: 해태 기준 그림이 정해져서, 아래 블록은 [기준 그림 문장] + 아래 블록만 쓴다(스타일 문장 포함).

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different object, not the reference character.

A single object illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
The whole object is visible with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not Japanese style: not a torii gate, not a shrine gate. Original design, not resembling Plants vs. Zombies.

Object: a cute Korean sotdae talisman pole that makes talismans for the player.
A single short, chunky wooden pole of warm-brown wood. On top sits one small, simple carved wooden bird (a Korean sotdae duck) with a round body and a short beak, facing RIGHT.
No face on the pole: the pole itself has no eyes, no mouth, no expression.
A Korean geumjul (twisted straw rope) is wrapped around the middle of the pole, and three big yellow paper talismans hang from it, each with one simple bold red swirl (abstract, not resembling any letter or character).
Warm colors only: warm-brown wood, straw-gold rope, yellow paper, red swirls, a little gold on the bird.
The overall shape is tall and slim, clearly different from a carved totem with a face.
```

## [달걀귀신] `egg_ghost` — 해태 그림 첨부 (`{BG}` = 초록 배경)
> 주의: 흰 소복 + 풀어헤친 긴 머리 = 일본 유레이(사다코) 이미지 → 댕기머리·저고리 고름으로 한국 표시. 반투명하게 그리면 초록이 비쳐 배경 제거가 안 되므로 불투명으로 받고, 투명감은 게임 코드로.

```
Match the line style of the attached reference image exactly: the same ink line weight and brush variation, the same single-step shading, the same chunky cute proportions and the same amount of detail. Use cold colors instead of the reference's warm colors. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background. No floor, no cast shadow, no scenery. No green anywhere on the character.
The character is fully opaque (not see-through), with clean solid edges.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not Japanese style: not a yurei, not Sadako, no loose wild hair covering the body. Original design, not resembling Plants vs. Zombies.

Character: a cute, slightly spooky Korean egg ghost (dalgyal gwisin), an enemy.
A big smooth egg-shaped head with absolutely no face: no eyes, no nose, no mouth.
Neat black hair combed back into a single long Korean braid (daenggi-meori) tied with a faded dusty-purple daenggi ribbon, the braid trailing behind.
A simple white Korean mourning hanbok (sobok): a short jeogori jacket with a visible goreum tie and a long skirt whose bottom fades into a wispy ghost tail instead of feet.
Cold desaturated colors only: bluish-gray and pale lavender whites, ink-black hair, faint purple shadows, a soft cold rim light. It must look clearly colder and paler than the warm golden haetae.
Pose: floating just above the ground and drifting forward, body leaning toward the LEFT, sleeves reaching forward to the LEFT, braid trailing behind to the right.
Mood: eerie but cute, a little sad and lonely, not horror, no blood.
```

## [배경] `yard` → `art_raw/bg/yard.png`
> 게임 화면 배치(1920×1080 기준): 왼쪽 담장 144px(7%), 위 카드바 176px(16%), 마당 9칸, 적 등장 구역 264px. 게임은 배경을 높이에 맞추고 왼쪽 기준으로 그려서 16:9 폰은 오른쪽이 잘림 → 대문은 오른쪽 끝이 아니라 2/3 지점(약 66~72%).

해태 그림을 첨부해서 아래 블록만 쓴다(스타일 문장 포함).

```
Match the art style of the attached reference image (ink line weight, brush variation, warm saturated colors, one step of shading), but draw a background scene with no characters at all.

A very wide 21:9 background for a 2D mobile lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, bold soft ink lines, flat colors with one step of shading.
Scene: the packed-earth front yard of a traditional Korean house (hanok) at dusk, seen from the side and slightly above (about 20 degrees).

Layout (keep exactly, from left to right):
- Far left edge (the first 7% of the width): a low traditional Korean stone-and-clay wall with a dark gray giwa tile roof, running from the top to the bottom of the image, lit by warm sunset light.
- From about 7% to about 66% of the width: the open yard. A wide, flat, empty area of smooth packed earth in warm sandy beige, very plain and low in contrast, with only a few tiny pebbles. Nothing stands in this area: no trees, no rocks, no props, no paths, no grid, no tiles, no lines.
- At about 66% to 72% of the width: a large traditional Korean wooden main gate (daemun) with a small giwa roof, standing open, with purple evening mist spilling through it into the yard.
- From about 72% to the right edge: outside the gate, a dark purple misty night path fading into fog.

Vertical layout: the top 16% of the image is the hanok roof eaves and sunset sky (orange on the left, purple on the right); the flat yard ground fills the rest of the height down to the bottom edge.
Lighting: warm orange sunset light on the left side of the yard, gradually turning cool purple toward the gate on the right.
The yard ground must be calm and low contrast so that small characters placed on it stand out clearly.
No characters, no people, no animals, no text, no letters, no watermark. Not a green grass lawn. Not Japanese style. Original design, not resembling Plants vs. Zombies.
```

---

## 결과가 아쉬울 때 덧붙일 문장
- 먹선이 끊겨 배경이 몸 안으로 샐 때: `The black outline must be fully closed around the whole silhouette, with no gaps.`
- 잘려서 나올 때(도구가 "가장자리/바닥에 닿음" 경고): `Zoom out: leave wide empty margins around the character; show the entire body including feet.`
- 바닥 그림자·땅이 같이 나올 때: `Floating on the plain background: no ground, no shadow, no props.`
- 방향이 틀릴 때: 수호물은 `facing RIGHT`, 잡귀는 `facing LEFT` 를 문장 끝에 한 번 더.
- 그림체가 기준 그림과 다를 때: 기준 그림 첨부를 확인하고 [기준 그림 문장]을 맨 앞에 다시 붙인다.
- 도구에서 "먹선 안쪽에 배경색 영역" 경고: 팔·다리 사이 틈이면 `python3 tools/import_art.py <id> --holes`, 흰 몸통이면 무시해도 된다(확인용 시트로 확인).
