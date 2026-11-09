# Gemini 프롬프트 3차 — 마당 2 "산속 서낭당" (2026-11-09, 사용자: "메인에 올리고 마당 2 구성안이랑 프롬프트 줘")

> 쓰는 법은 gemini_prompts_2.md와 같다. **해태 기준 그림(`art_raw/_anchor/haetae.png`)을 첨부**하고 아래 블록을 그대로 넣는다(스타일 문장이 블록 안에 들어 있음).
> 저장 이름 = 게임 데이터 id: `art_raw/chars/<id>.png`, 배경은 `art_raw/bg/shrine.png`.
> 받은 뒤 `python3 tools/import_art.py` → `tools/out/contact_sheet.png`로 확인.
> 원칙(2차와 같음): 수호물은 따뜻한 색·오른쪽을 봄, 잡귀는 차가운 색·왼쪽을 봄, 140px에서 읽히게 큰 모양 몇 개, 받침대·바닥·그림자 없음.

## 뽑는 순서 (8장)
1. 배경 `shrine` — 분위기가 정해져야 캐릭터 색을 맞추기 쉬움
2. 수호물 3: `eomnamu`(엄나무 가지) → `chae`(체) → `salt_jar`(소금 단지)
3. 잡귀 3: `dueoksini`(두억시니) → `yagwanggwi`(야광귀) → `bulgasari`(불가사리)
4. 보스 `imugi`(이무기)

---

## [배경] `shrine` → `art_raw/bg/shrine.png`
> 마당 1(민속촌 마당)과 같은 배치 규칙: 위 1/6 띠에 풍경, 아래 5/6은 텅 빈 바닥, 오른쪽 3/4 지점에 좁은 입구 + 안개.
> 마당 1 교훈: 숫자를 많이 쓰면 구역 띠를 그려 버림 → 숫자는 최소, "가이드 선 그리지 말 것".
> 시도 기록: ① (2026-11-09) 컨셉 좋음(돌무더기·오색천 신목·소나무·산능선·안개 산길) — 사용자: "컨셉은 좋아, 근데 위 상단이 너무 기니깐 건물 배치하면 이상할것가아". 풍경이 높이의 약 49%까지 내려옴(마당 1 배경은 약 28%에서 바닥 시작, 게임의 맨 윗줄은 화면 높이 약 25%부터). 1024×459 저해상도. → ① 그림을 첨부해 "풍경만 위로 줄여" 고치기:
> `Edit the attached image. Keep exactly the same art style, colors, dusk-to-night lighting and all the same elements (stone cairn, sacred tree with five-colored cloth strips, pine trees, mountain ridges, misty path opening between pine trees on the right, stars). Change only the layout: shrink all of the scenery and move it up, so that the line where the flat clearing begins is at about one fifth of the image height from the top. Everything (cairn, trees, mountains, sky) must fit in that top fifth, drawn smaller and further away. The lower four fifths of the image must be the open, empty, flat clearing with nothing standing on it. Keep it a flat, straight-on front view. Keep the misty path opening at the same horizontal position on the right. Do not draw any guide lines, zone bands or frames. No text, no watermark. High resolution, very wide 20:9.`

```
Match the art style of the attached reference image (ink line weight, brush variation, saturated colors, one step of shading), but draw a background scene with no characters at all.

A very wide 20:9 background for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
The place: a small clearing on a mountain pass in Korea, in front of a village guardian shrine (seonangdang), at dusk turning into night.
IMPORTANT camera: a flat, straight-on front view like a theater stage, with almost no perspective. All horizontal lines are perfectly horizontal; nothing converges or tilts.

Along the very top of the image, as one thin horizontal band that fits entirely in the top sixth of the image: a low stone cairn (a mound of piled field stones) of the seonangdang, an old sacred tree with a thick twisted trunk whose branches are tied with strips of five-colored cloth (red, blue, yellow, white, black) fluttering, a few tall pine trees, and far behind them layered blue-green mountain ridges in the style of a Korean ink landscape. Dusk sky above, deep orange-pink on the left turning to dark indigo with a few stars on the right. The lower five sixths of the image is the empty clearing.

About three quarters of the way to the right: a narrow mountain path opening between two old crooked pine trees, with cold blue-purple night mist flowing out of it toward the left. The opening is narrow and stands at the back, in the top part of the image.
To the right of the opening: dark misty mountain forest fading into fog.

The clearing: one wide, flat, calm area of packed mountain earth in soft grey-brown with a hint of moss green, very low contrast, with only a few tiny pebbles and a few fallen pine needles. Nothing stands in the clearing: no trees, no rocks, no stone cairns, no paths, no grid, no shadows.
Lighting: the last warm dusk light on the left of the clearing, slowly turning cool blue-purple near the path opening on the right.
Do not draw any guide lines, zone bands, frames or borders. No characters, no people, no animals, no text, no letters, no watermark. Not Japanese style (no torii, no Japanese shrine). Not resembling Plants vs. Zombies.
```

---

## 수호물 (따뜻한 색, 오른쪽을 봄, `{BG}` = 흰 배경)

### [엄나무 가지] `eomnamu` — 두억시니를 푸는 수호물
> 민속: 엄나무(음나무) 가시 가지를 대문 위에 걸어 잡귀가 못 들어오게 했다. 게임: 튼튼한 가시 울타리, 무는 잡귀가 가시에 찔려 다침.

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different object, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Original design, not resembling Plants vs. Zombies (not a wall-nut, not a cactus).

Character: a cute guardian made of a bundle of thorny eomnamu (Korean prickly castor-oil tree) branches tied together with a twisted straw rope into a short, sturdy, chunky shape, like a little thorny hedge standing on its own. A few big, simple, cone-shaped thorns stick out of the branches (about eight large thorns, not hundreds of tiny ones). One large round leaf with five pointed lobes on top like a little hat.
A simple face on the front of the bundle: small determined eyes and a stubborn little frown, looking toward the RIGHT.
Colors: warm brown bark, golden straw rope, olive-green leaf, cream-colored thorn tips.
Pose: standing firm, slightly leaning forward to the RIGHT, ready to block.
Mood: prickly, stubborn and dependable, cute.
```

### [체] `chae` — 야광귀를 푸는 수호물
> 시도 기록(2026-11-09): ① 아래 블록 — 얼굴이 작아 게임 크기에서 안 보이고 막대가 체를 안 받쳐 떠 보임 ② 다리·팔·큰 얼굴 — 사용자: "너무 유아틱하다" ③ **해태 + 청사초롱 그림 두 장 첨부**, 팔 없이 짧은 발, 짙은 눈썹·가는 눈·능청스러운 웃음 → 채택(사용자: "이대로 가자")
> 민속: 설날 밤 야광귀가 신발을 훔치러 오는데, 체를 걸어 두면 체 구멍을 세다가 날이 새서 도망간다. 게임: 지나가던 잡귀가 체 구멍을 세느라 잠깐 멈춤, 야광귀는 체를 못 뛰어넘음.

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different object, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Original design, not resembling Plants vs. Zombies.

Character: a cute guardian made from a traditional Korean round sieve (che): a round wooden rim made of a thin bent wooden band, with a woven mesh inside drawn as a simple, clear grid of about six by six large square holes. The sieve stands upright on its edge, hung on a short wooden peg stand with a small straw rope loop at the top.
A simple face on the wooden rim at the front: big round curious eyes and a small proud smile, looking toward the RIGHT.
Colors: warm honey-colored wood, golden-tan mesh, a small red cloth ribbon tied on the rope.
Pose: standing upright, slightly tilted toward the RIGHT, as if showing off its many holes.
Mood: clever and a little smug, cute.
```

### [소금 단지] `salt_jar` — 불가사리를 푸는 수호물
> 민속: 잡귀나 나쁜 기운을 쫓을 때 소금을 뿌린다. 게임: 앞으로 소금을 흩뿌려 가까운 잡귀를 다치게 하고 살짝 밀어냄(불이 아니라 불가사리에게도 잘 들음).

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different object, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark (no characters written on the jar). Not pixel art, not 3D, not anime. Original design, not resembling Plants vs. Zombies.

Character: a cute, round, chubby Korean onggi earthenware jar used for salt, with a slightly tilted lid, and a heap of white coarse salt crystals showing at the top. Two small stubby clay arms, one holding a little wooden scoop full of salt, raised as if about to throw it.
A simple face on the belly of the jar: fierce little eyebrows and a brave open mouth, looking toward the RIGHT.
Colors: warm dark brown glazed clay with a lighter brown band, white salt crystals, light wooden scoop.
Pose: leaning toward the RIGHT with the scoop pulled back, ready to throw.
Mood: feisty and brave, cute.
```

---

## 잡귀 (차가운 색, 왼쪽을 봄)

### [두억시니] `dueoksini` — 크고 힘센 잡귀 (`{BG}` = 흰 배경)
> 민속: 사람을 짓누르고 해친다는 힘센 귀신. 게임: 체력 많고 느리지만 무는 힘이 아주 셈 — 장승도 금방 부숨. 엄나무 가시에 물면 오히려 다침.

```
Match the line style of the attached reference image exactly: the same ink line weight and brush variation, the same single-step shading, the same chunky cute proportions and the same amount of detail. Use cold, dull colors instead of the reference's warm colors. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese oni, no horns, no tiger-skin loincloth, no club. Original design, not resembling Plants vs. Zombies.

Character: a cute but heavy Korean ghost brute, an enemy. A big, round, hunched, boulder-like body with very broad shoulders and huge heavy fists, a small head sunk between the shoulders, a messy dark topknot of hair, and tattered grey-blue mourning cloth wrapped around the waist.
Face: small glowing pale eyes under one heavy brow, a wide grumpy mouth with two blunt lower teeth, looking toward the LEFT.
Colors: cold slate grey-blue skin, darker blue-grey shadows, pale ice-colored eyes, faded grey cloth.
Pose: lumbering forward to the LEFT with one big fist raised to smash.
Mood: heavy, grumpy and strong, a little scary but still cute, not gory.
```

### [야광귀] `yagwanggwi` — 빠르고 몰래 다니는 잡귀 (`{BG}` = 초록 배경)
> 민속: 설날 밤 내려와 사람들의 신발을 신어 보고 맞는 걸 훔쳐 간다는 귀신. 체 구멍을 세다가 날이 새면 달아난다. 게임: 빠르고 수호물을 뛰어넘어 뒤의 부적 걸개까지 감(체와 장승은 못 넘음).

```
Match the line style of the attached reference image exactly: the same ink line weight and brush variation, the same single-step shading, the same chunky cute proportions and the same amount of detail. Use cold colors instead of the reference's warm colors. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background. No floor, no cast shadow, no scenery. No green anywhere on the character.
The character is fully opaque with a clean, closed black ink outline. No glow, no light rays, no soft aura, no sparkles around it.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese yokai. Original design, not resembling Plants vs. Zombies.

Character: a cute, sneaky little Korean night ghost (yagwanggwi), an enemy. A small, light, round body wrapped in a dark navy hooded cloak, short legs tiptoeing, and two long thin arms. It is hugging one stolen traditional Korean straw shoe (jipsin) under one arm, and wears another mismatched shoe on one foot.
Face: inside the hood, a pale bluish face with two big round sly eyes and a small mischievous grin, looking back over its shoulder toward the LEFT direction it is running.
Colors: dark navy and indigo cloak, pale cold blue face, straw-colored shoes as the only warm accent.
Pose: tiptoeing quickly to the LEFT in a sneaky crouch, one finger near its lips as if saying "shh".
Mood: sneaky, playful and a little eerie, not scary.
```

### [불가사리] `bulgasari` — 쇠를 먹고 커지는 잡귀 (`{BG}` = 흰 배경)
> 민속: 쇠붙이를 먹고 자라며 불로도 죽지 않았다는 상상의 동물. 게임: 불(해태 불꽃)에 덜 다치고, 수호물을 먹으면 커짐. 소금 단지가 잘 들음.

```
Match the line style of the attached reference image exactly: the same ink line weight and brush variation, the same single-step shading, the same chunky cute proportions and the same amount of detail. Use cold, dull metallic colors instead of the reference's warm colors. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese baku, not a Godzilla-like monster. Original design, not resembling Plants vs. Zombies.

Character: a cute, chunky, four-legged Korean bulgasari, the legendary iron-eating beast, an enemy. A stocky body like a small bear crossed with a boar, covered with a few large overlapping plates that look like dark iron, a short thick tail, a round snout, and small round ears. A bent iron spoon and a few iron nails stick out of its mouth as if it is chewing them.
Face: small hungry eyes and a wide chewing mouth, looking toward the LEFT.
Colors: cold dark gunmetal grey and blue-grey iron plates, a slightly rusty brown on the edges, pale grey belly.
Pose: walking heavily to the LEFT, head lowered, chewing.
Mood: greedy and stubborn, cute and a little spooky, not scary.
```

---

## 보스

### [이무기] `imugi` — 마당 2 보스 (`{BG}` = 흰 배경)
> 민속: 용이 되지 못하고 물속에 사는 큰 뱀. 게임: 체력이 아주 많고, 몇 초마다 옆 줄로 몸을 옮김(한 줄만 막아서는 못 막음).
> 줄 높이에 들어가야 하므로 **옆으로 길게 누운 몸이 아니라 S자로 몸을 세운 모양**으로.

```
Match the line style of the attached reference image exactly: the same ink line weight and brush variation, the same single-step shading, the same chunky cute proportions and the same amount of detail. Use cold colors instead of the reference's warm colors. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown small in the game (about 180 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no water, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Chinese or Japanese dragon: no legs, no claws, no wings, no long whiskers, no pearl. Original design, not resembling Plants vs. Zombies.

Character: a cute but mighty Korean imugi, a giant serpent that has not yet become a dragon, an enemy boss. A thick, round snake body coiled into a compact upright S-shape so that the whole creature is about as tall as it is wide, the head raised high. Two small rounded stubs on the head where horns have not yet grown. A few large smooth scales on the back, a lighter belly with wide plates.
Face: big glaring eyes with slit pupils, a wide mouth slightly open showing two small fangs, looking toward the LEFT.
Colors: cold deep teal and dark blue-green body, pale aqua belly, a faint silvery sheen on the scales, pale yellow eyes as the only bright accent.
Pose: rearing up and leaning toward the LEFT, about to slither forward.
Mood: proud, menacing and powerful, but still cute and readable, not gory.
```

---

## 2026-11-09 잡귀 다시 쓰기 (사용자: "두억시니는 적이니깐 왼쪽을 봐야하는거 아냐 ?", "야광귀도 오른쪽보고있어 … 프롬프트 다시 줘바")
> 1차 결과: 두억시니는 근육이 자세한 서양 오우거풍(귀여운 비율 아님, 머리 작음) + 오른쪽을 봄. 야광귀는 그림은 좋았으나 오른쪽을 봄(→ 가져올 때 좌우 뒤집기로 써도 됨).
> 바꾼 점: ① **해태 + 물귀신 그림 두 장 첨부**(선은 해태, 귀여운 잡귀 비율·찬 색은 물귀신) ② 방향을 여러 방식으로 겹쳐 씀: "얼굴·코가 그림 왼쪽 가장자리를 향함 / 오른쪽에서 왼쪽으로 / 등·꼬리는 오른쪽" ③ 근육·오우거·트롤 금지.
> 블록 본문은 대화에 준 그대로(두억시니·야광귀·불가사리·이무기). 공통 머리말:

```
Match the ink line style of the FIRST attached image exactly: the same ink line weight and brush variation, the same single-step shading and the same amount of detail.
Match the character proportions and enemy look of the SECOND attached image: a cute, chunky, big-headed enemy in cold colors. Draw a different character, not either reference.
```
> 방향 문장(공통 형식): `IMPORTANT direction: it walks from the right side of the image toward the LEFT edge. Its face, nose and eyes point toward the LEFT edge of the image; its back/tail is on the right side.`
