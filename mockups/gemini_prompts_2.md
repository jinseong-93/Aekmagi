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
> 게임 화면 배치(1920×1080 기준, 긴 폰은 오른쪽으로 늘어남): 담장 144 · 마당 1512(9칸) · 대문 구역 264 · (긴 폰만) 안개. 게임은 배경을 높이에 맞추고 왼쪽 기준으로 그린다.
> 그래서 20:9 그림 기준 가로 위치: 담장 0~6% / 마당 6~69% / 대문 69~80%(보통 폰에선 화면 오른쪽 끝) / 안개 80~100%(보통 폰에선 잘림). 위 15%만 뒷담·하늘.
> 시도 기록(최종 채택: ③): ③ 숫자 없이 "위쪽 아주 얇은 뒷담 띠, 거의 다 바닥, 왼쪽 담장 없음, 가이드 띠 그리지 말 것" → 채택. ② 퍼센트 숫자를 넣었더니 그림 위에 반투명 구역 띠를 그려 버림 + 뒷담이 위 절반.
> ① 위에서 내려다본 입체 마당 — 분위기 좋음. 그러나 원근이 강해 뒷담이 위 30%를 차지(맨 윗줄 해태가 담 위에 섬), 비스듬한 담장이 칸과 어긋남, 대문이 마지막 칸을 덮음, 1024×434 저해상도, 워터마크 → 정면·평평한 무대 구도로 변경.

해태 그림을 첨부해서 아래 블록만 쓴다(스타일 문장 포함).

```
Match the art style of the attached reference image (ink line weight, brush variation, warm saturated colors, one step of shading), but draw a background scene with no characters at all.

A very wide 20:9 background for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
IMPORTANT camera: a flat, straight-on front view like a theater stage, with almost no perspective. All horizontal lines are perfectly horizontal; nothing converges or tilts. No side walls going into the distance, no corner of the yard visible.

Layout, from left to right (keep these proportions exactly):
- 0% to 6% of the width: a low traditional Korean stone wall with a giwa tile roof, drawn as a straight vertical band from top to bottom.
- 6% to 69% of the width: the open yard. One wide, flat, completely empty area of smooth packed earth in calm sandy beige, very low contrast, only a few tiny pebbles. Nothing stands here: no walls, no trees, no rocks, no props, no paths, no shadows of buildings, no grid.
- 69% to 80% of the width: a traditional Korean wooden main gate (daemun) seen straight from the front, doors wide open, purple evening mist flowing out of it toward the left.
- 80% to 100% of the width: dark purple misty night outside the gate, fading into fog.

Vertical layout: only the top 15% of the image is a thin straight band of the back wall's giwa roof line and sunset sky (orange on the left, purple on the right). From 15% down to the very bottom, the flat yard ground fills everything.
Lighting: warm orange sunset light on the left of the yard, slowly turning cool purple near the gate on the right.
No characters, no people, no animals, no text, no letters, no watermark. Not a grass lawn. Not Japanese style. Not resembling Plants vs. Zombies.
```


## [배경 v2 — 민속촌 마당] `yard` → `art_raw/bg/yard.png` (2026-11-08, 사용자: "민속촌분위기가 덜나는것 같아")
> v1이 아쉬웠던 이유: 한국적인 요소(기와 뒷담·대문)가 화면에서 가려지는 자리에 있었고, 화면 85%가 빈 모래 바닥. 기와담·대문은 양반집 느낌.
> 지금 게임 배치(배치 손보기 후)에서 그림이 실제로 보이는 곳:
>  - 위쪽 띠(높이 약 16%): 카드바가 반투명이라 카드 사이·오른쪽 빈 곳으로 비친다 → 초가지붕·돌담·감나무·장독대를 여기에.
>  - 왼쪽 세로 띠(폭 약 6%): 비상 부적 뒤로 옅게 비친다 → 돌담.
>  - 대문: 16:9 화면에서 대문 구역은 폭 264px뿐(v1 대문은 440px라 반이 잘림) → **좁은 사립문**. 위치는 대략만 맞으면 됨(받은 뒤 AI가 재서 data/layout.json scene.bg_gate_center_frac에 넣음).
>  - 오른쪽 끝 5%는 화면에 안 나옴(Gemini 워터마크 자리).
>  - 가운데 넓은 마당은 칸·캐릭터가 올라가므로 지금처럼 차분하게.
> v1 교훈: 퍼센트 숫자를 많이 쓰면 그림 위에 구역 띠를 그려 버림 → 숫자는 최소로, "가이드 선 그리지 말 것".
> v2 시도 기록: ① (2026-11-08) 민속촌 분위기 좋음(초가·감나무·장독대·돌담·사립문). 그러나 뒷담 띠가 높이의 41%까지 내려와 맨 위 두 줄이 담과 겹침 — 사용자: "벽쪽에 우리 캐릭터가 배치되는게 맘에안드는데". 1024×459 저해상도, 워터마크가 오른쪽 90% 자리. → 뒷담을 위 1/6 안으로(아래 블록에 반영). 먼저 ① 그림을 첨부해 "뒷담만 위로 올려" 고치기를 시도:
> `Edit the attached image. Keep the same art style, colors, sunset lighting and all the same elements (thatched roofs, persimmon tree, onggi jars, stone wall, brushwood gate, purple mist, stone wall on the left edge). Change only the layout: move the whole back stone wall, the jars, the roofs, the tree and the gate up and make them smaller, so that the bottom edge of the back stone wall is at about one sixth of the image height from the top. Everything behind the wall must fit in that top sixth. The lower five sixths of the image must be the open, empty, flat sandy yard, with nothing standing on it. Keep it a flat, straight-on front view. Do not draw any guide lines, zone bands or frames. No text, no watermark.`

해태 그림을 첨부해서 아래 블록만 쓴다.

```
Match the art style of the attached reference image (ink line weight, brush variation, warm saturated colors, one step of shading), but draw a background scene with no characters at all.

A very wide 20:9 background for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
The place: the front yard of a humble farmhouse in a traditional Korean folk village, at sunset.
IMPORTANT camera: a flat, straight-on front view like a theater stage, with almost no perspective. All horizontal lines are perfectly horizontal; nothing converges or tilts. No side walls going into the distance.

Along the very top of the image, as one thin horizontal band that fits entirely in the top sixth of the image: a low dry-stone wall (doldam) made of round field stones, and behind it the rounded golden rice-straw thatched roofs (choga) of village houses, a persimmon tree with bare branches and bright orange persimmons, and a row of brown onggi earthenware jars on a stone platform (jangdokdae), all drawn small and far away. Sunset sky above them, orange on the left turning purple on the right. The bottom edge of the back stone wall is about one sixth of the image height from the top. The lower five sixths of the image is the empty yard.

On the far left edge, from top to bottom: a narrow vertical band of the same dry-stone wall with a small straw cap on top, like the left border of the yard.

About three quarters of the way to the right: a small, narrow, rustic brushwood gate (sarimun) made of woven twigs between two plain wooden posts, standing open, with purple evening mist flowing out of it toward the left. The gate is narrow, much narrower than a house door, and it stands in the top part of the image, at the back wall.
To the right of the gate: dark purple misty dusk outside the village, fading into fog.

The yard: one wide, flat, calm area of packed earth in soft sandy beige, very low contrast, with only a few tiny pebbles and a few faint wisps of straw. Nothing stands in the yard: no trees, no rocks, no jars, no paths, no grid, no shadows of buildings.
Lighting: warm orange sunset light on the left of the yard, slowly turning cool purple near the gate on the right.
Do not draw any guide lines, zone bands, frames or borders. No characters, no people, no animals, no text, no letters, no watermark. Not a grass lawn. Not Japanese style. Not resembling Plants vs. Zombies.
```


## [앱 아이콘] → art_raw/icon/icon.png (2026-11-08, 사용자: "앱 아이콘 프롬프트 줘")
> 원칙: 글자 없음(Gemini가 한글을 깨뜨림, 이름은 아이콘 아래에 따로 나옴) · 정사각형 꽉 찬 배경 · 둥근 모서리 그리지 않음(아이폰이 깎음) · 크고 단순한 그림 하나(홈 화면에선 손톱만 함). 해태 그림 첨부.
> 받으면 AI가 1024×1024로 맞추고 작은 크기에서 알아보는지 확인 → game/icon.png·iOS 내보내기 설정에 넣음.

A안(추천) — 해태 얼굴 크게:
```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated colors, the same single-step shading. Use the same haetae character.

A square mobile app icon, 1024 x 1024 pixels.
Subject: a close-up of the cute haetae's head and chest, facing slightly to the right, brave and friendly expression, big eyes, the curly red and jade-green mane filling much of the frame, the gold bell visible at the chest. The head is large and centered, filling about 75% of the icon, with nothing important near the edges.
Background: a simple, full-bleed sunset gradient from warm orange at the bottom-left to deep purple at the top-right, with one faint yellow talisman paper with red brush strokes floating behind the haetae. Keep the background simple and soft so the haetae stands out.
The background must cover the whole square edge to edge. No rounded corners, no border, no frame, no drop shadow around the icon.
No text, no letters, no numbers, no watermark. Not pixel art, not 3D, not photorealistic, not anime.
```

B안 — 부적 + 해태:
```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated colors, the same single-step shading.

A square mobile app icon, 1024 x 1024 pixels.
Subject: a large traditional Korean talisman (bujeok): a tall yellow paper with a red double border and bold abstract red brush strokes (no readable letters or characters), with a red square seal stamp at the bottom, glowing softly, held up proudly in the mouth of the cute haetae from the reference image, whose head peeks in from the bottom-right corner looking up at it.
The talisman and the haetae's head together fill about 75% of the icon, centered, with nothing important near the edges.
Background: full-bleed deep purple dusk with faint drifting mist, darker at the edges.
The background must cover the whole square edge to edge. No rounded corners, no border, no frame.
No text, no letters, no numbers, no Chinese characters, no watermark. Not pixel art, not 3D, not photorealistic, not anime.
```


## [제목 로고] → art_raw/ui/title_logo.png (2026-11-08, 사용자: "제목 로고 프롬프트도 줘")
> 주의: Gemini는 한글 글자를 자주 틀림 — "액막이" 세 글자의 획을 꼭 확인. 해태 그림 첨부 안 함(글자 정확도가 우선). 초록 배경으로 받아 가져오기 도구로 투명하게 → 첫 화면 제목 자리.
> 몇 번 해도 틀리면 대안: 무료 한글 붓 글꼴(예: 나눔손글씨 붓, OFL)로 제목만 바꾸기.

```
A game title logo, wide horizontal layout (about 3:1), centered, with wide empty margins on all sides.
The logo is exactly these three Korean letters: 액막이 (Hangul: 액, 막, 이 — "aek-mak-i"). Spell them exactly; every stroke must be correct and clearly readable. No other letters, no English, no Chinese characters.
Style: bold, energetic traditional Korean brush calligraphy (seoye), thick black ink strokes with dry-brush texture at the ends, slightly playful and friendly like a cute cartoon game, not scary. Each letter has a thin cream outline so it stays readable on both light and dark backgrounds.
Accent: a small red square seal stamp (dojang) at the lower right of the last letter, filled red with abstract white marks only (no readable characters).
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background. No green anywhere in the logo. No shadow, no gradient, no texture, no scenery behind the letters.
No watermark, no frame, no border. Not 3D, not pixel art.
```
글자가 틀렸을 때 덧붙이기:
```
The letters are wrong. Write exactly 액막이: first 액 (ㅇ+ㅐ+ㄱ), then 막 (ㅁ+ㅏ+ㄱ), then 이 (ㅇ+ㅣ). Keep the same style.
```

---

## 결과가 아쉬울 때 덧붙일 문장
- 먹선이 끊겨 배경이 몸 안으로 샐 때: `The black outline must be fully closed around the whole silhouette, with no gaps.`
- 잘려서 나올 때(도구가 "가장자리/바닥에 닿음" 경고): `Zoom out: leave wide empty margins around the character; show the entire body including feet.`
- 바닥 그림자·땅이 같이 나올 때: `Floating on the plain background: no ground, no shadow, no props.`
- 방향이 틀릴 때: 수호물은 `facing RIGHT`, 잡귀는 `facing LEFT` 를 문장 끝에 한 번 더.
- 그림체가 기준 그림과 다를 때: 기준 그림 첨부를 확인하고 [기준 그림 문장]을 맨 앞에 다시 붙인다.
- 도구에서 "먹선 안쪽에 배경색 영역" 경고: 팔·다리 사이 틈이면 `python3 tools/import_art.py <id> --holes`, 흰 몸통이면 무시해도 된다(확인용 시트로 확인).


---

## [장승] `jangseung` — 해태 그림 첨부 (`{BG}` = 흰 배경)
> 역할: 혼불을 멈추는 유일한 벽(체력 높음). 게임에서 "든든한 벽"으로 읽혀야 함 — 넓고 묵직한 실루엣.
> 부적 걸개(솟대: 가는 기둥 + 새)와 겹치지 않게: 장승은 굵고 큰 얼굴이 핵심, 새·부적 없음. 몸에 글씨(천하대장군 등) 금지.

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no characters or writing carved on the body. No watermark. Not pixel art, not 3D, not anime. Not a Native American totem pole, not Japanese style. Original design, not resembling Plants vs. Zombies.

Character: a cute but sturdy Korean jangseung, a carved wooden village guardian post. A short, very thick and wide log of warm brown wood, as wide as it is tall, so it reads as a solid wall.
The top half is one huge carved face: big round bulging eyes, thick bold eyebrows, a wide toothy grin, a big round nose, rosy red cheeks — brave, stubborn and friendly, not scary.
On top of the head: a black traditional Korean official's hat (gwanmo) with small side wings.
The lower half is plain wood with a few big carved lines, like a stubborn chest. No arms, no legs, no birds, no talismans.
Warm colors only: warm brown wood, red face paint on the cheeks, black hat, a little gold trim.
Pose: standing firmly, face turned toward the RIGHT.
```


---

## [혼불] `honbul` — 해태 그림 첨부 (`{BG}` = 초록 배경)
> 시도 기록: ① 매끈한 스티커풍(선 굵기 일정, 반짝임) ② 붓선 외곽선 문장 추가 → 채택. 게임에선 0.8배로 표시.
> 역할: 빠르고 약한 잡귀, 공격수를 뛰어넘고 장승에서만 멈춤. 통통 튀며 뛰어넘는 느낌이 실루엣에 보여야 함.
> 빛번짐(glow)을 그리면 배경 제거 때 테두리가 지저분해지므로 "빛 없이 깔끔한 외곽선"으로 받고, 빛은 나중에 게임 코드로.

```
Match the line style of the attached reference image exactly: the same ink line weight and brush variation, the same single-step shading, the same chunky cute proportions and the same amount of detail. Use cold colors instead of the reference's warm colors. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background. No floor, no cast shadow, no scenery. No green anywhere on the character.
The character is fully opaque with a clean, closed black ink outline. No glow, no light rays, no soft aura, no sparkles around it.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not Japanese hitodama or onibi style. Original design, not resembling Plants vs. Zombies.

Character: a cute, slightly spooky Korean honbul, a wandering soul fire, an enemy. A round, bouncy teardrop-shaped blue flame with a pale icy-white core, and a short wavy flame tail flicking behind it.
Two simple hollow dark eye holes on the front of the flame, looking toward the LEFT, mischievous and restless. No mouth, no arms, no legs.
Cold colors only: icy blue, deep blue, pale cyan-white core, dark navy shading.
Pose: mid-hop, leaping forward to the LEFT in a small arc, the tail streaming back to the right.
Mood: quick, playful and a little eerie, not scary.
```


---

## [청사초롱] `cheongsachorong` — 해태 그림 첨부 (`{BG}` = 흰 배경)
> 역할: 푸른 빛을 쏴서 잡귀를 느리게 함. 청사초롱 = 위 청색 · 아래 홍색 비단 등. 수호물이라 따뜻한 색이 주인공(빨강·금), 파랑은 전통 배색이라 허용.
> 빛번짐 금지(빛은 게임 코드로). 해태·장승처럼 얼굴이 있어 살아 있는 수호물로 보이게.

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
The character is fully opaque with a clean, closed ink outline. No glow, no light rays, no soft aura around it.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese paper lantern (chochin), not a Chinese red lantern. Original design, not resembling Plants vs. Zombies.

Character: a cute living Korean cheongsachorong, the traditional silk lantern. A chunky rounded lantern whose silk is deep red on the lower half and blue on the upper half, with a carved dark-wood frame, a small curved wooden top cap and short red tassels hanging at the bottom.
The lantern hangs from a short, sturdy wooden pole stand with a little curved arm, so the whole thing stands on the ground by itself.
A small friendly face on the red silk: round eyes and a gentle determined smile, looking toward the RIGHT.
Warm colors lead: deep red, gold trim, dark wood; the blue silk is only the upper band.
Pose: standing upright, the lantern tilted slightly forward to the RIGHT as if shining its light at enemies.
```


> 청사초롱 시도 기록: ① 받침대에 건 둥근 등 — 등이 작고 홍등 같음 ② 육각 등 — 틀이 얼굴을 가리고 가구 같음 ③ "등 모양 물건이 아니라 등불 캐릭터": 짧은 발, 얼굴 크게, 오른쪽으로 기울임 → 채택. 위 프롬프트 대신 아래를 쓴다.

```
(청사초롱 채택 프롬프트) ... Character: a cute lantern spirit based on the Korean cheongsachorong silk lantern — a living character, not an object.
Its whole body is one chunky lantern: silk panels that are deep red on the lower two-thirds and blue on the top band, with gold cloud trim, and a thin dark-wood frame only along the edges (no bars across the front).
A big, clearly visible face on the red silk: round bright eyes, determined eyebrows, a small brave smile.
On top, the curved wooden handle and cap sit like a little hat. Short red tassels hang from the bottom like a skirt.
Two short stubby wooden feet so it stands on its own. No pole, no stand.
Warm colors lead: deep red, gold, dark wood; blue only on the top band.
Pose: leaning forward toward the RIGHT, as if shining its light at enemies, lively and brave.
```

---

## [물귀신] `water_ghost` — 해태 그림 첨부 (`{BG}` = 흰 배경)
> 역할: 체력 4배의 튼튼한 잡귀, 지나간 칸에 물웅덩이. 묵직하고 둥근 실루엣.
> 주의: "젖은 긴 머리로 얼굴을 가린 귀신"은 일본 유령(사다코) 이미지 → 쓰지 않는다. 연잎 모자 + 물풀 머리카락 + 물방울 몸으로 한국 물귀신 느낌.
> 초록 배경은 청록색 몸과 섞이므로 흰 배경.

```
Match the line style of the attached reference image exactly: the same ink line weight and brush variation, the same single-step shading, the same chunky cute proportions and the same amount of detail. Use cold colors instead of the reference's warm colors. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no puddle, no cast shadow, no scenery.
The character is fully opaque with a clean, closed ink outline. No glow, no splash effects around it.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese yurei, not Sadako: the face is NOT covered by long hair. Original design, not resembling Plants vs. Zombies.

Character: a cute, slightly spooky Korean water ghost (mulgwisin), a big tough enemy. A heavy, round, chubby body made of deep teal water, like a big wobbly water drop, with a few drips running down its sides.
On its head, a big round lotus leaf worn like a hat, with a few strands of dark seaweed hanging down behind it like hair (the face stays fully visible).
A sleepy, gloomy face: two small round glowing pale eyes and a wide flat frowning mouth.
Two short stubby arms reaching forward.
Cold colors only: deep teal, dark blue-green, pale aqua highlights, dark seaweed green-black.
Pose: trudging slowly and heavily toward the LEFT, leaning forward, water dripping behind it to the right.
Mood: gloomy and stubborn, eerie but cute, not horror.
```


> 물귀신 시도 기록: ① 축 처진 물방울 — 약해 보임 ② "크고 강하게" — 근육질 사람 몸(배꼽·발가락), 정면, 귀여움 사라짐 ③ "사람 몸 아님, 큰 물 덩어리, 귀여운 큰 머리, 고집스러운 얼굴, 왼쪽으로 덮쳐 옴" → 채택. 게임 표시 1.15배.

---

## [도깨비] `dokkaebi` — 해태 그림 첨부 (`{BG}` = 흰 배경)
> 역할: 놓으면 방망이를 치켜들었다가 3×3을 한 번 강타하고 떠나는 "비장의 한 방". 방망이가 실루엣의 주인공.
> 주의: 빨간 피부·뿔 둘·호랑이 가죽·쇠몽둥이 = 일본 오니. DESIGN "일본 요괴풍 섞지 않기". 한국 도깨비 = 뿔 하나, 울퉁불퉁한 나무 방망이, 장난기.

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime.
NOT a Japanese oni: no red or blue oni skin, no two horns, no tiger-skin loincloth, no iron spiked club. Original design, not resembling Plants vs. Zombies.

Character: a cute, mischievous Korean dokkaebi, a playful goblin guardian. Stocky and short with a big head, warm tan-orange skin, a single short stubby horn in the middle of the forehead, wild shaggy dark hair, big round eyes and a huge cheeky toothy grin.
Wearing a short sleeveless jeogori-style vest in deep red with a gold trim, and loose baggy pants tied at the ankles, bare feet.
Holding a big wooden dokkaebi club (bangmangi): a thick knobbly wooden club covered with round bumps, as big as its own body.
Warm colors only: tan-orange skin, deep red vest, gold trim, warm brown club.
Pose: winding up for a big swing, the club raised high over its shoulder with both hands, body twisted back, facing RIGHT, ready to smash.
Mood: playful, strong and a little cheeky, not scary.
```


> 도깨비 시도 기록: ① 사람 아이(원시인)에 뿔 — 요괴로 안 보임 ② 귀면와 얼굴 요괴 — 좋지만 노랑·곱슬 갈기라 해태와 헷갈림 ③ 그림 첨부 후 "색만 바꿔" — Gemini가 원래 색을 붙잡고 무시 ④ 새 대화에서 처음부터 "밤색 피부, 검은 덥수룩 머리, 해태와 다른 색" → 채택. 교훈: 색을 바꿀 땐 수정 요청보다 처음부터 다시 뽑기.

---

## [그슨대] `geuseundae` — 해태 그림 첨부 (`{BG}` = 흰 배경) — 10스테이지 보스
> 민담: 쳐다볼수록 커지는 그림자 귀신. 게임: 시간이 갈수록 커지고, 체력 절반에서 작은 그림자 4개로 갈라짐.
> 한국 표시: 찢어진 검은 갓. 빛번짐 금지(노란 눈은 단색으로), 가장자리는 반투명 연기 대신 또렷한 외곽선.

```
Match the line style of the attached reference image exactly: the same ink line weight and brush variation, the same single-step shading, the same chunky cute proportions and the same amount of detail. Use dark cold colors instead of the reference's warm colors. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown small in the game, so it must read clearly: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
The character is fully opaque with a clean, closed ink outline. No glow, no smoke clouds, no transparent wisps around it.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese yokai, not a grim reaper. Original design, not resembling Plants vs. Zombies.

Character: Geuseundae, a Korean shadow ghost that grows taller the more you look at it — the boss. A tall, looming, chubby shadow figure made of deep purple-black darkness, shaped like a big hooded blob with a long flowing robe that ends in a few ragged pointed tails at the bottom instead of feet.
On its head, a big tattered black Korean gat (wide-brimmed traditional horsehair hat), slightly tilted.
A big face area of pure shadow with two large round flat yellow eyes (no glow) and a wide sly crescent grin.
Two long shadowy arms with wide spread hands reaching forward.
Cold dark colors only: deep purple-black, indigo, a little dark violet shading, flat yellow eyes.
Pose: looming forward over its prey toward the LEFT, arms spread wide.
Mood: big, eerie and a little menacing, but still cute, not horror.
```

## [작은 그림자] `shadow_small` — 그슨대 그림 첨부 (`{BG}` = 흰 배경)
> 그슨대가 갈라져 나온 작은 녀석 4마리. 그슨대를 줄인 꼬마판으로 보여야 함.

```
Match the attached reference character exactly in style, colors and design, but draw a tiny, cute baby version of it: a small round shadow blob with the same deep purple-black body, the same flat yellow round eyes and sly grin, wearing a tiny tattered black gat. Short stubby shadow arms, ragged tail at the bottom. Scurrying quickly toward the LEFT.
Full body with wide empty space around it; plain flat pure white background; no glow, no smoke, no shadow, no text, no watermark. Clean closed ink outline.
```
