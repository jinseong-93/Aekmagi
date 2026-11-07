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

## [해태] — 기준 그림 (`{BG}` = 흰 배경)

```
Character: a small haetae, the Korean mythical guardian lion-dog. Cream-colored round body, curly jade-green mane and green tail tuft, a small gold horn on the forehead, big round friendly but brave eyes, a red ribbon collar with a small gold bell.
Pose: standing on four legs in a ready stance, facing RIGHT, mouth slightly open as if about to breathe fire. Do not draw any fire or flame effect.
Mood: a warm, brave little protector.
```

## [부적 걸개] `talisman_stand` (`{BG}` = 흰 배경)

```
Character: a small wooden talisman stand. Two short dark-wood posts with a crossbar and a tiny traditional giwa tile roof on top. Three yellow paper talismans hang from the crossbar, each decorated with abstract red brush swirls (not readable letters). A small cute face carved on the crossbar, smiling.
Pose: standing upright, front-facing turned slightly to the RIGHT.
Mood: cheerful, it gives the player resources.
```

## [달걀귀신] `egg_ghost` (`{BG}` = 초록 배경)

```
Character: a cute, slightly spooky Korean egg ghost (dalgyal gwisin). A smooth egg-shaped white head with no face at all, long straight black hair falling behind, a flowing white robe like a simple hanbok. The whites are cool and slightly bluish-gray, desaturated, a little translucent-looking, with a soft cold rim light.
Pose: floating just above the ground and drifting forward, facing LEFT, sleeves hanging down.
Mood: eerie but cute, not horror, no blood.
```

## [배경] `yard` — 마당 한 장 (스타일 블록 대신 아래 블록만 사용)

```
A wide 21:9 side-view background for a 2D mobile lane-defense game, cartoon illustration with Korean folk painting (minhwa) flavor, bold soft ink lines, flat colors with one step of shading.
Scene: the packed-earth front yard of a traditional Korean house at dusk, seen from the side and slightly above (about 20 degrees). The open, flat yard ground fills the middle 80% of the image height and the full width, plain and low in contrast so that characters placed on it stand out.
Left edge: a low traditional stone wall with a dark gray giwa tile roof, warm sunset light. Right edge: a large wooden main gate (daemun) slightly open, with purple evening mist spilling in. Sky at the very top: orange sunset on the left blending into purple on the right.
No characters, no animals, no grid or tiles drawn on the ground, no text, no watermark.
```

---

## 결과가 아쉬울 때 덧붙일 문장
- 먹선이 끊겨 배경이 몸 안으로 샐 때: `The black outline must be fully closed around the whole silhouette, with no gaps.`
- 잘려서 나올 때(도구가 "가장자리/바닥에 닿음" 경고): `Zoom out: leave wide empty margins around the character; show the entire body including feet.`
- 바닥 그림자·땅이 같이 나올 때: `Floating on the plain background: no ground, no shadow, no props.`
- 방향이 틀릴 때: 수호물은 `facing RIGHT`, 잡귀는 `facing LEFT` 를 문장 끝에 한 번 더.
- 그림체가 기준 그림과 다를 때: 기준 그림 첨부를 확인하고 [기준 그림 문장]을 맨 앞에 다시 붙인다.
- 도구에서 "먹선 안쪽에 배경색 영역" 경고: 팔·다리 사이 틈이면 `python3 tools/import_art.py <id> --holes`, 흰 몸통이면 무시해도 된다(확인용 시트로 확인).
