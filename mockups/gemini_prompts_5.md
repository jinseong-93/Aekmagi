# Gemini 프롬프트 5차 — 마당 3 "밤의 궁궐" (2026-11-25, 사용자: "3라운드까지 만들까?" → AI 추천 궁궐 → "진행하자 궁궐로")

> 쓰는 법은 3차(gemini_prompts_3.md)와 같다. **해태 기준 그림(`art_raw/_anchor/haetae.png`)을 첨부**하고 아래 블록을 그대로 넣는다.
> 잡귀는 3차에서 배운 대로 **해태 + 물귀신 두 장 첨부**(선은 해태, 귀여운 잡귀 비율·찬 색은 물귀신) + 방향 문장을 겹쳐 쓴다(블록 안에 이미 들어 있음).
> 수호물이 유아틱하게 나오면 3차 체처럼 **해태 + 청사초롱 두 장 첨부**로 다시.
> 저장 이름 = 게임 데이터 id: `art_raw/chars/<id>.png`, 배경은 `art_raw/bg/palace.png`.
> 받은 뒤 `python3 tools/import_art.py` → `tools/out/contact_sheet.png`로 확인.
> 원칙(2·3차와 같음): 수호물은 따뜻한 색·오른쪽을 봄, 잡귀는 차가운 색·왼쪽을 봄, 140px에서 읽히게 큰 모양 몇 개, 받침대·바닥·그림자 없음.
> 금지 공통: 일본풍(여우 가면·도리이·신사·오니), 중국 용·서유기 인물, 실제 사람 얼굴, 글자.

## 뽑는 순서 (8장)
1. 배경 `palace` — 분위기가 정해져야 캐릭터 색을 맞추기 쉬움
2. 수호물 3: `bangsangsi`(방상시) → `deumeu`(드므) → `cheoyong`(처용탈)
3. 잡귀 3: `gumiho`(구미호) → `hwama`(화마) → `yeoksin`(역신)
4. 보스 `daejeok`(지하국 대적, 머리 아홉)

---

## [배경] `palace` → `art_raw/bg/palace.png`
> 마당 1·2와 같은 배치 규칙: 위 1/6 띠에 풍경, 아래는 텅 빈 바닥, 오른쪽 3/4 지점에 좁은 입구 + 안개.
> 마당 2 교훈: 풍경이 높이의 절반까지 내려오면 못 씀 → "top sixth"를 여러 번 강조. 숫자는 최소, 가이드 선 금지.
> 바닥은 궁궐 마당의 넓적한 박석(돌판). 게임 칸과 헷갈리지 않게 **돌판 줄눈은 아주 흐리게, 바둑판처럼 반듯하지 않게**.

```
Match the art style of the attached reference image (ink line weight, brush variation, saturated colors, one step of shading), but draw a background scene with no characters at all.

A very wide 20:9 background for a 2D side-view lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, high resolution.
The place: the wide stone-paved front courtyard of a Joseon-dynasty Korean royal palace, at night under a full moon.
IMPORTANT camera: a flat, straight-on front view like a theater stage, with almost no perspective. All horizontal lines are perfectly horizontal; nothing converges or tilts.

Along the very top of the image, as one thin horizontal band that fits entirely in the top sixth of the image: a low stone-and-plaster palace wall and the long, low tiled roofs of corridor buildings with gently curved eaves, painted in red, green and blue dancheong patterns, a few small round bronze water vessels (deumeu) standing in front of the buildings, and far behind them dark mountain ridges. Night sky above, deep indigo with a big pale full moon on the left and a few stars on the right. The lower five sixths of the image is the empty courtyard.

About three quarters of the way to the right: a narrow palace side gate with red wooden doors standing half open, under a small tiled roof, with cold blue-purple night mist flowing out of it toward the left. The gate is narrow and stands at the back, in the top part of the image.
To the right of the gate: dark misty palace wall and roofs fading into fog.

The courtyard: one wide, flat, calm area of large, irregular, rough granite paving stones (bakseok) in soft pale grey, with very faint, uneven seams that do NOT form a regular grid, very low contrast, with only a few tiny pebbles. Nothing stands in the courtyard: no buildings, no statues, no lanterns, no vessels, no paths, no grid, no shadows.
Lighting: warm moonlight and a little warm lantern glow on the left of the courtyard, slowly turning cool blue-purple near the gate on the right.
Do not draw any guide lines, zone bands, frames or borders. No characters, no people, no animals, no text, no letters, no signboards, no watermark. Not Chinese or Japanese style (no Forbidden City, no pagoda, no torii, no Japanese castle). Not resembling Plants vs. Zombies.
```

---

## 수호물 (따뜻한 색, 오른쪽을 봄, `{BG}` = 흰 배경)

### [방상시] `bangsangsi` — 구미호를 푸는 수호물
> 민속: 궁중 나례(섣달그믐 잡귀 쫓는 의식) 맨 앞에 서던 방상시. 황금빛 눈이 네 개 달린 탈을 쓰고 창과 방패를 들고 잡귀를 쫓았다.
> 게임(안): 네 눈으로 둔갑을 꿰뚫음 — 자기 줄에서 둔갑한 잡귀(구미호)를 드러내 다른 수호물이 맞힐 수 있게 하고, 창으로 가까운 잡귀를 찌름.

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different character, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese oni or samurai, no Chinese opera mask. Original design, not resembling Plants vs. Zombies.

Character: a cute, short, chunky Korean bangsangsi, the masked exorcist of the old royal court ritual, a guardian. A big round wooden mask covers the whole head: a golden-yellow face with FOUR big round golden eyes in two rows, thick black eyebrows, and a wide fierce grin. A short red robe with a dark bear-fur cape over the shoulders. In one hand a short spear with a red tassel, in the other a small round wooden shield painted with a simple red and blue swirl.
The mask and all four eyes look toward the RIGHT.
Colors: golden-yellow mask, red robe, dark brown fur cape, light wood spear and shield with red and blue paint.
Pose: a bold stance leaning toward the RIGHT, spear pointing forward, shield raised.
Mood: brave, loud and watchful, a little funny, cute.
```

### [드므] `deumeu` — 화마를 푸는 수호물
> 민속: 궁궐 건물 앞에 물을 채워 둔 넓적한 청동 그릇. 불귀신(화마)이 불을 지르러 왔다가 물에 비친 제 얼굴을 보고 놀라 달아난다고 했다.
> 게임(안): 공격은 없음. 같은 줄로 다가온 화마가 물에 비친 제 모습에 놀라 불을 못 뿜고 잠깐 멈춤 — 그동안 다른 수호물이 깎음. 화마 불에 타지 않음.

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different object, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark (no characters cast on the bronze). Not pixel art, not 3D, not anime. Original design, not resembling Plants vs. Zombies.

Character: a cute, wide, round Korean deumeu, a large bronze water vessel from a royal palace, standing on three short stubby legs. Two round ring handles on the sides. The top is open and full of clear blue water with a bright, shiny reflection like a mirror.
A simple face on the front of the bronze belly: calm round eyes and a small confident smile, looking toward the RIGHT.
Colors: warm bronze with a few soft green patina spots, a gold rim, bright clear blue water with a white shine.
Pose: standing firm and steady, very slightly tilted toward the RIGHT, as if holding up its water like a mirror.
Mood: calm, steady and wise, cute.
```

### [처용탈] `cheoyong` — 역신을 푸는 수호물
> 민속: 삼국유사 처용 설화. 역신(병을 옮기는 귀신)이 처용의 너그러움에 감복해 "처용의 얼굴을 그린 문에는 들어가지 않겠다"고 맹세했다. 그래서 처용 얼굴을 문에 붙여 병을 막았다(처용무의 붉은 탈).
> 게임(안): 둘레 3×3 수호물은 병에 걸리지 않고 걸린 병도 낫게 함. 역신은 처용탈 칸 앞에서 더 못 오고 뒤로 물러남(담장 쪽으로 못 감).

```
Match the art style of the attached reference image exactly: the same ink line weight and brush variation, the same warm saturated palette, the same single-step shading, the same chunky cute proportions and the same amount of detail. Draw a different object, not the reference character.

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese Noh mask, not a Chinese opera mask. Original design, not resembling Plants vs. Zombies.

Character: a big, round, friendly Korean Cheoyong mask hung on a short wooden post like a guardian, the mask that keeps sickness away from the gate. A wide red face with a broad, generous smile showing white teeth, big kind eyes, a large round nose, long ears with gold earrings, and a black hat on top decorated with a sprig of peach blossoms and a few red peach fruits. Five-colored cloth strips (red, blue, yellow, white, black) hang down from the post below the mask.
The face looks toward the RIGHT.
Colors: warm red face, black hat, pink peach blossoms, red peaches, warm wood post, bright cloth strips.
Pose: the mask leans slightly toward the RIGHT with a big welcoming but firm smile.
Mood: generous, cheerful and unshakable, cute.
```

---

## 잡귀 (차가운 색, 왼쪽을 봄)
> 공통 머리말(해태 + 물귀신 두 장 첨부 — 3차 끝 "다시 쓰기"와 같음):
```
Match the ink line style of the FIRST attached image exactly: the same ink line weight and brush variation, the same single-step shading and the same amount of detail.
Match the character proportions and enemy look of the SECOND attached image: a cute, chunky, big-headed enemy in cold colors. Draw a different character, not either reference.
```

### [구미호] `gumiho` — 둔갑하는 잡귀 (`{BG}` = 초록 배경)
> 민속: 꼬리 아홉 달린 여우가 사람(흔히 여인)으로 둔갑해 홀린다. 게임(안): 둔갑한 동안은 수호물이 못 알아봐서 쏘지 않음(맞지 않음) — 방상시의 네 눈이 줄을 비추면 본모습이 드러나 맞음. 수호물 앞에서는 본모습으로 돌아와 묾.
> 일본 키쓰네와 섞이지 않게: 여우 가면·방울·붉은 도리이·흰 무녀복 금지. 한복 + 아홉 꼬리.

```
(공통 머리말)

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background. No floor, no cast shadow, no scenery. No green anywhere on the character.
The character is fully opaque with a clean, closed black ink outline. No glow, no light rays, no soft aura, no sparkles around it.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Japanese kitsune: no fox mask, no bells, no shrine-maiden clothes, no torii. Original design, not resembling Plants vs. Zombies.

IMPORTANT direction: it walks from the right side of the image toward the LEFT edge. Its face, nose and eyes point toward the LEFT edge of the image; its tails are on the right side.

Character: a cute, sly Korean gumiho, the nine-tailed fox, an enemy. A small fox standing on its hind legs, wearing a short pale-blue Korean hanbok jacket (jeogori) with a long dark-navy skirt, as if pretending to be a court lady. NINE fluffy tails fan out behind it like a big round fan, each tail with a pale tip. Pointed fox ears, a long fox snout.
Face: narrow sly eyes with a cold glint, a small sneaky smile, looking toward the LEFT.
Colors: cold silver-white and pale lavender fur, pale-blue jacket, dark-navy skirt, a tiny red ribbon as the only warm accent.
Pose: tiptoeing elegantly to the LEFT, one sleeve raised to hide half of its face.
Mood: sly, elegant and tricky, a little eerie but cute, not scary.
```

### [화마] `hwama` — 불을 뿜는 잡귀 (`{BG}` = 흰 배경)
> 민속: 궁궐에 불을 지르는 불귀신. 드므·해치가 막는다고 했다. 게임(안): 처음으로 **멀리서 공격하는 잡귀** — 2칸 앞 수호물에게 불을 뿜음(벽 뒤 공격수가 탐). 불이라 해태 불꽃이 거의 안 듦. 드므 앞에선 놀라 멈춤.
> 차가운 색 규칙: 불귀신이지만 **푸른 도깨비불 색**(혼불과 겹치지 않게 몸은 크고 숯덩이 같게).

```
(공통 머리말)

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Western devil (no horns, no pitchfork), not a Japanese oni. Original design, not resembling Plants vs. Zombies.

IMPORTANT direction: it walks from the right side of the image toward the LEFT edge. Its face, nose and eyes point toward the LEFT edge of the image; its back is on the right side.

Character: a cute, chunky Korean hwama, the fire demon that sets palaces on fire, an enemy. A round, squat body like a big lump of charcoal with glowing cracks, short stubby legs, two small arms. On top of its head and down its back burns a big flame shaped like messy hair. Its cheeks are puffed out as if it is about to blow fire.
Face: small angry eyes and puffed cheeks with a round open mouth, looking toward the LEFT.
Colors: dark charcoal-grey body, cracks and flame in cold eerie blue and pale cyan with white-hot centers (not orange), pale cyan eyes.
Pose: stomping to the LEFT, leaning forward, cheeks puffed, ready to blow a stream of fire.
Mood: hot-tempered and grumpy, a little spooky but cute, not gory.
```

### [역신] `yeoksin` — 병을 옮기는 잡귀 (`{BG}` = 초록 배경)
> 민속: 처용 설화의 역신(疫神) — 병(역병)을 옮기는 귀신. 게임(안): 물린 수호물이 "병"에 걸려 느려지고(공격 간격↑), 병은 옆 칸 수호물에게 번짐. 처용탈 둘레에선 못 번지고 낫는다.
> 무섭거나 징그럽지 않게: 콧물·고름·벌레 금지. 축 처진 감기 귀신 느낌.

```
(공통 머리말)

A single character illustration for a 2D mobile lane-defense game, shown very small in the game (about 140 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure chroma-key green (#00FF00) background. No floor, no cast shadow, no scenery. No green anywhere on the character.
The character is fully opaque with a clean, closed black ink outline. No glow, no soft aura, no sparkles around it.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a plague doctor, no beak mask, no skull, no bugs, no gore. Original design, not resembling Plants vs. Zombies.

IMPORTANT direction: it walks from the right side of the image toward the LEFT edge. Its face, nose and eyes point toward the LEFT edge of the image; its back is on the right side.

Character: a cute, droopy Korean yeoksin, the sickness spirit, an enemy. A small, round, sleepy ghost wrapped in a long, loose, faded purple-grey robe that drags on the ground, with very long sleeves. A thick knitted scarf around its neck. It carries a small cloth bundle on a stick over one shoulder, with a few pale purple spots drifting out of the bundle like little puffs.
Face: half-closed tired eyes with dark circles, a red runny-looking round nose, and a small sneezing mouth, looking toward the LEFT.
Colors: faded purple-grey and dull lavender robe, pale grey-blue skin, a red nose as the only warm accent, pale purple puffs.
Pose: shuffling slowly to the LEFT, slightly hunched, about to sneeze.
Mood: gloomy, sniffly and a little creepy, but cute and harmless-looking, not disgusting.
```

---

## 보스

### [지하국 대적] `daejeok` — 마당 3 보스, 머리 아홉 (`{BG}` = 흰 배경)
> 민속: 「지하국 대적 퇴치」 — 땅 밑 나라의 머리 아홉 달린 괴물(아귀 귀신)이 공주를 잡아가고, 한량이 찾아가 물리친다. 궁궐 마당의 마지막 적으로 어울림.
> 게임(안): 아주 크고 **세 줄을 함께 밟고 옴**(가운데 줄 + 위·아래 줄의 앞 칸 수호물도 묾). 체력이 줄 때마다 머리가 떨어지고(9 → 6 → 3) 그때마다 빨라짐. 액막이는 가운데 줄에만 크게 듦.
> 줄 높이 제한이 있으므로 **머리 아홉이 위로 높게 뻗지 않고 몸통 둘레에 부채꼴로 둥글게** 모여 있게.

```
(공통 머리말)

A single character illustration for a 2D mobile lane-defense game, shown small in the game (about 200 pixels tall), so it must read clearly at that size: few, large shapes.
Full body with wide empty space on all four sides; nothing cropped. Side view, three-quarter, from slightly above (about 20 degrees).
Background: a plain, perfectly flat pure white (#FFFFFF) background. No floor, no cast shadow, no scenery.
No text, no letters, no watermark. Not pixel art, not 3D, not anime. Not a Greek hydra with snake necks, not a Japanese Orochi, not a Chinese dragon. Original design, not resembling Plants vs. Zombies.

IMPORTANT direction: it walks from the right side of the image toward the LEFT edge. Its main face points toward the LEFT edge of the image; its back is on the right side.

Character: a cute but huge Korean daejeok, the nine-headed monster king of the underground kingdom, an enemy boss. A big, round, heavy body like a hairy boulder, wearing a torn, dark royal robe with a crooked golden belt, on two short thick legs. NINE small round heads sprout from the top and shoulders of the body, gathered close together in a compact rounded fan shape around one bigger main head in the front; the whole creature is about as tall as it is wide. Each head has messy dark hair and a different grumpy expression (angry, hungry, sleepy, sneering), all small and simple.
Main face: big glaring eyes and a wide mouth with two blunt fangs, looking toward the LEFT.
Colors: cold dark indigo and blue-black fur and skin, dull purple robe, tarnished pale-gold belt, pale yellow eyes as the only bright accent.
Pose: stomping heavily to the LEFT, arms wide, all nine heads leaning forward.
Mood: greedy, loud and overwhelming, a final boss, but still cute and readable, not gory.
```
