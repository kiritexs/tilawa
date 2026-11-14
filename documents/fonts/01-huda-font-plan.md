# The Huda font: findings and fixes

Status (2026-10-19):
- **Phases 1 and 2 are done.** The app renders King Fahd's text, and it
  ships the edited font, **Tilawa Hafs**.
- **The owner checked it on screen and approved it** (2026-10-19).
- Phase 3 is open.

The problems the owner reported (2026-10-18):
- marks combine or overlap;
- waqf marks drift away from their words and collide with the line above
  or below;
- the spacing is uneven.

## How to look at it: the font lab

```bash
flutter test test/font_lab --run-skipped --update-goldens
```

This renders the verses in `test/font_lab/verses.json` into
`test/font_lab/out/<face>-<variant>.png`. They go through the app's own
DTO, mapper and `Word.textFor(face)`, and are laid out exactly like the
verse stage: the real `WordView`, in a `Wrap` with the same spacing, at
34 px. Every word's layout box is outlined in red, so **ink crossing an
outline is a collision**.

| Variant | What it is |
|---|---|
| `app` | Each bundled face, as the app shows it |
| `candidate` | `tool/font_lab/build/Tilawa-Hafs.otf`, the build script's latest output, before it's installed |

- **Adding verses:** list them in `tool/font_lab/fetch_fixture.py` and run
  it. It needs the network; the tests don't.
- **Normal runs:** `flutter test` skips the lab (`dart_test.yaml`). Its
  images and the build folder are gitignored.

## What was wrong

### 1. Waqf marks were cut off from their words (rendering)

- `text_uthmani` puts a **space before every waqf mark** (`رَيْبَ ۛ`):
  4,364 places in the Qur'an.
  - A waqf mark is a *combining* mark, so after a space it has no letter
    to attach to.
  - It was drawn on its own, offset up and to the left.
- `quranSpan` enlarged waqf marks 1.3× by putting them in **their own
  text run**.
  - A combining mark in a separate run is shaped alone, so it never
    attached.
  - Scaled from the baseline, the marks reached about 3,080 units, far
    above the line.
  - Those runs also made each word with a waqf taller than its
    neighbours, which made the line spacing uneven.

### 2. The text encoding didn't match the font (rendering)

KFGQPC designed its Hafs fonts for its own encoding, `text_qpc_hafs`.
quran.com serves it too, with the same words in the same positions.

| | `text_uthmani` | `text_qpc_hafs` |
|---|---|---|
| Waqf | space + mark | mark attached |
| Sukun | U+0652 | U+06E1 (the mushaf's sukun) |
| Dagger alif | tatweel + ٰ (shows a stretched bar) | ٰ directly |
| Ikhfa tanween | U+064B U+06ED | U+0657 |

### 3. Defects in the font file itself

- **No mushaf sukun on screen.**
  - The font *has* a proper `uni06E1` glyph, with anchors in every mark
    lookup and its own GSUB rules.
  - But `cmap` mapped U+06E1 to the round sukun, `afii57458`.
- **Small waqf marks.** That's why the app had been enlarging them.
- **No no-break space (U+00A0).**

**Coverage was never the problem.** Every face covers the whole Qur'an
in the encoding it is given. One exception: Amiri Quran lacks U+065E in
`text_qpc_hafs`, so it stays on `text_uthmani`.

## What was done

### Phase 1: render correctly (app code)

- **Both texts are fetched.**
  - `QuranRemoteDataSource.verses` asks for both
    `text_uthmani,text_qpc_hafs`.
  - `Word` carries `text` (standard Unicode, used for copying and search)
    and `textQpc`.
  - The mapper joins each waqf mark to its word in `text`.
- **Each face picks its encoding.**
  - `QuranFace.encoding` is either `unicode` or `kingFahd`.
  - `Word.textFor(face)`, in `presentation/widgets/common/quran_text.dart`,
    picks the matching text.
  - The fixed snippets are spelled in King Fahd's encoding (overlay
    preview, theme preview), or chosen by encoding (basmala card).
- **Marks stay in one run.** `quranSpan` and `waqfScale` are gone, and
  `WordView` draws plain `Text`.
- **Line heights were left as they were.** With every word box now the
  same height, the lab shows no ink outside the boxes at the existing
  values.

### Phase 2: the edited font, Tilawa Hafs

`tool/font_lab/build_font.py` builds it from the untouched original,
`tool/font_lab/sources/KFGQPC-Hafs-v09.otf`, using fontTools from the STT
venv:

```bash
python tool/font_lab/build_font.py            # writes tool/font_lab/build/, for the lab
python tool/font_lab/build_font.py --install  # also copies it to assets/fonts/
```

1. **Mushaf sukun:** U+06E1 is mapped to `uni06E1`. No new glyph or
   anchors were needed.
2. **Pause marks (U+06D6–U+06DB) are 1.25× larger** (`--waqf-scale`).
   - Each mark is scaled about its own mark anchor. Every mark has the
     same anchor in all GPOS lookups (the script checks this), so all
     attachments stay exact.
   - The `.calt` variants are composites of these marks, so they follow.
   - Hints for the changed outlines are dropped.
   - The tallest mark now reaches 2,539. Over the highest base anchor,
     that is about 2,614 units, still under the line box's top at
     line height 2.0 (about 2,730).
   - The saktah (U+06DC) is left alone. It is also a mark-to-mark base.
3. **NBSP:** U+00A0 is mapped to the space glyph. A new glyph would have
   needed `hdmx`/`LTSH` entries.
4. **Rename:** the family is "Tilawa Hafs" (PostScript name
   `TilawaHafs-Regular`), so it never clashes with an installed KFGQPC
   font. `DSIG` and `VDMX` are dropped, since the edit made them stale.
5. **The metrics are unchanged** (ascent 2,400, descent 1,200).
   - Flutter doesn't clip ink to them.
   - Raising them would likely change line spacing on Windows, since this
     font doesn't set USE_TYPO_METRICS.

The app's face keeps its id `kfgqpc-2010`, so saved settings carry over.
Only its family changed, to `Tilawa Hafs`. KFGQPC Hafs V22 was removed
entirely. Nothing it had was needed, since `uni06E1` was already in the
Huda font.

### After the owner's looks on screen (2026-10-19)

- **The real cause of the merged marks: letter spacing.**
  - The app's text theme (Manrope on Material 3) gives body text
    `letterSpacing: 0.25`, and the verse text inherited it.
  - When letter spacing isn't zero, Flutter turns off the font's
    ligatures. This font draws many mark combinations through them, for
    example `uni0670_uni0653`, the small alif with its madda on top.
  - So in the app, يَٰٓأُخۡتَ lost its small alif and put the madda on the
    fatha, and stacks such as أُمُّ and بَغِيّٗا ran together.
  - `AppTypography.quran` now pins `letterSpacing: 0`. A test in
    `theme_and_overlay_test.dart` guards it.
  - Trap for probes: a bare `Text` outside `MaterialApp` has no theme, so
    it shapes correctly and hides the bug. The font lab runs inside
    `MaterialApp`, like the app.
- **Two font edits were tried for that symptom, then removed.**
  - They were a 1.3× taller small alif, and the fatha on the lengthened
    ya/ha of يَٰٓ/هَٰٓ moved down and right.
  - With ligatures working, the original positions match the printed
    mushaf (checked against quran.com's King Fahd page font and the
    owner's reference): the fatha high over the letter's head, and the
    small alif with the madda resting on it.
- **Stacked marks blurred together** (19:28: يَٰٓأُ, أُمُّ, بَغِيّٗا).
  - Mostly the ligature loss above.
  - Independently, Tilawa Hafs draws its letters small for its em (alif
    0.64 em; Scheherazade 0.71, and the app scales that face 1.08×). So
    the face also got `sizeScale: 1.15`.
  - The lab still shows no ink outside the word boxes.
- **Bright points on faint words** (19:26).
  - The font's connecting strokes overlap at every join.
  - Upcoming words were drawn in see-through ink (28% white), so each
    overlap was painted twice and showed as a brighter dot.
  - `WordView` now draws solid ink and fades the whole word with
    `Opacity`.
  - The spoken word never had this problem: it is drawn through a
    `ShaderMask` layer.
- **Probing font variants in Flutter:** fonts that share an internal
  family name may be cached as one typeface. Give each variant its own
  name.

## Phase 3: open

- A golden test that fails if any word's ink leaves its box (a pixel
  check on the lab images), so regressions are caught.
- Waqf colour (some mushafs tint them). This would be a style tweak, not
  a font change.
- If the owner wants the marks bigger still, re-run the script with a
  higher `--waqf-scale` and check 2:255 and 4:176 in the lab.

## Licence note

The font is KFGQPC's Uthmanic Hafs v0.09. Its embedded EULA forbids
modification. KFGQPC couldn't be reached to ask for permission
(2026-11-14), so the edited font ships with an open notice (the README's
"Qur'an font notice") and will be replaced with the unmodified original
if KFGQPC objects. `assets/fonts/LICENSE-KFGQPC.txt` lists the edits.
