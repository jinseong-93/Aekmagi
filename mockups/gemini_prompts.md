# Gemini 목업 프롬프트 — 테마 3종 비교용

사용법: 테마마다 [공통 블록] + [테마 블록]을 이어 붙여 한 번에 넣는다. 영어 프롬프트가 이미지 결과가 더 안정적이다.
같은 공통 블록을 쓰면 세 장의 화면 구도가 같아서 테마만 비교할 수 있다.
테마마다 2~3장 뽑고, 마음에 드는 1장을 골라 비교한다.

---

## [공통 블록]

```
A gameplay screenshot of a 2D mobile lane-defense game, landscape 16:9, pixel art style.
Crisp hand-placed pixel art, 32x32 pixel character sprites shown at 4x integer scale, no anti-aliasing, no blur, limited 32-color palette, 1-pixel dark outlines, light from the top-left.
Camera: straight side view, flat 2D, no perspective tilt.

Screen layout (keep exactly):
- Top bar across the full width: on the left a resource counter showing a resource icon and the number "150"; next to it a row of 5 unit cards, each card a small square frame with a unit icon and a cost number (50, 100, 50, 175, 150); on the far right a horizontal wave progress bar about 60% full.
- Below the top bar: a 5-row x 9-column grid of square tiles filling most of the screen, with subtle alternating tile colors so each lane is clearly readable.
- Far left edge: a defensive wall column (the player's base) running the full height of the grid.
- Far right edge: a darker enemy spawn zone where enemies enter.
- Player units stand inside tiles in the left half of the grid, all facing right. The leftmost column holds resource-producing units in every row.
- Enemies walk in from the right side in the right half of the grid, facing left, some already touching the player's front units.
- A few small projectiles fly from player units to the right along their row.

Readability rules: player units and enemies must be instantly distinguishable by color temperature and silhouette. Background and tiles are lower in contrast than the characters. Mid-game moment, slightly tense but not crowded.
Do not include: plants, zombies, sunflowers, lawnmowers, grass lawns, any existing game characters or logos, watermarks, Korean or English text other than the numbers listed above.
```

---

## [테마 A] 글리치 OS — 버그가 침공한 옛날 컴퓨터

```
Theme: inside an old 1990s computer desktop being invaded by glitch bugs.
Background and tiles: teal desktop wallpaper color, tiles in two shades of teal like a desktop grid. Top bar styled like a gray retro operating-system window with a navy title strip; the resource is a green memory chip icon.
Player wall (left): an orange brick firewall column.
Player units (clean, crisp, cheerful retro-OS icons with tiny cute faces):
- memory chip that produces resources (green circuit board with gold pins),
- white mouse-cursor sniper shooting tiny white pixel bits,
- burning brick firewall block (blocker),
- gray recycle-bin that swallows enemies,
- yellow zipped folder that explodes in an area.
Enemies (same pixel style but corrupted with a glitch effect: red/cyan chromatic offset, horizontal slice displacement, noise):
- dark red beetle "bug",
- purple spiky virus blob,
- a pop-up warning window enemy (white window with a red X and a yellow "!" icon) that is two tiles wide and covers part of the board,
- a boss: a small blue "error screen" monster with a sad face.
Enemy spawn zone: dark area with scan lines and digital noise.
Mood: playful, nostalgic, the glitch effect is the only messy thing on an otherwise clean screen.
```

---

## [테마 B] 한국 요괴 — 장승과 도깨비가 잡귀를 막는 마당

```
Theme: Korean folklore yard at dusk, guardians defending against ghosts.
Background and tiles: a packed-earth yard of a traditional Korean house, warm sand and clay checker tiles with small pebbles. Top bar styled like hanji paper with a dark wooden frame; the resource is a yellow talisman (bujeok) with red brush marks.
Player wall (left): a low traditional wall with a dark gray giwa tile roof running vertically.
Player units (warm, cute, chunky, dancheong colors: red, green, gold, blue):
- yellow paper talisman hanging on a stick that produces resources,
- small haetae guardian lion (cream body, green curly mane) breathing small fireballs,
- tall wooden jangseung totem pole with a wide-eyed grinning face and black hat (blocker),
- red-and-blue cheongsachorong lantern that slows enemies,
- red dokkaebi goblin with a yellow horn swinging a wooden club (area attack).
Enemies (cool, desaturated, semi-transparent; dark ink, purple and teal):
- egg ghost (dalgyal gwisin): a smooth white faceless head with long black hair and white robe,
- water ghost (mulgwisin): teal dripping figure, hair covering the face,
- a tall shadow spirit (geuseundae) with glowing yellow eyes, taller than one tile,
- small blue will-o'-the-wisp flames (dokkaebibul).
Enemy spawn zone: dark purple misty night area.
Mood: cute folklore, not horror; warm guardians versus cold ghosts.
```

---

## [테마 C] 이불 요새 — 인형들이 악몽을 막는 밤의 침대

```
Theme: a child's bed at night turned into a fort, toys defending against nightmares.
Background and tiles: a patchwork quilt, each tile a different muted pastel patch (pink, mint, lavender, cream, sky blue) with dotted stitching lines, dimly lit by moonlight with a soft vignette. Top bar is a deep navy night sky with a few tiny stars; the resource is a smiling glow-in-the-dark star.
Player wall (left): a stack of white pillows forming a soft fort wall.
Player units (soft pastel toys, cute faces):
- smiling glow-in-the-dark star with a soft yellow glow (resource producer),
- toy soldier in red coat, blue trousers and tall black hat shooting small cotton balls,
- fluffy white pillow block (blocker),
- small flashlight casting a yellow light cone along its row that slows enemies,
- brown teddy bear (strong unit).
Enemies (near-black purple silhouettes with glowing eyes, slightly ragged edges):
- small shadow blobs with two glowing white eyes,
- a dark hand reaching up from under the bed,
- a dark storm-cloud nightmare with a tiny yellow lightning bolt,
- a bigger shadow monster with glowing red eyes.
Enemy spawn zone: pitch-black area beyond the edge of the bed.
Mood: cozy and slightly spooky, bedtime story; pastel warmth versus dark silhouettes.
```

---

## 결과가 아쉬울 때 덧붙일 문장

- 픽셀이 뭉개질 때: `Strict pixel art: every pixel is a hard square, no gradients, no smoothing, no painterly texture.`
- 격자가 무너질 때: `The 5x9 tile grid must be clearly visible and perfectly aligned; every unit sits centered in exactly one tile.`
- 너무 복잡할 때: `Fewer units, more empty tiles, clean composition, readable at phone size.`
- PvZ처럼 나올 때: `Original art direction, must not resemble Plants vs. Zombies in any way.`
- 캐릭터 시트로 따로 보고 싶을 때: 공통 블록 대신 `A pixel art character sheet on a plain background, 32x32 sprites at 4x scale, side view facing right, each character labeled by position only, no text.` + 테마 블록의 유닛·적 목록
