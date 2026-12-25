# Paper theme — round 4: colour-theory evaluation

Round 4 steps back from individual screens and evaluates the palette itself
against the process and criteria in four articles on colour-scheme design.
It proposes five changes. Each was measured before and after, in numbers and
in real Ghostty captures. Seven other ideas were tested and rejected.

Nothing on `paper-theme` has changed. The proposal is one patch
(`candidate.patch`, 5 files) that passes the full `paper/verify.sh`.

## Sources and what each contributed

| Source | Criteria taken from it |
|---|---|
| Solarized (Schoonover) | Choose in a perceptual space. Keep accents in a narrow lightness band and justify any outlier. Text must be as readable on a highlight as on the background. Lower brightness contrast is fine only if hues stay distinct. Test on miscalibrated displays, in changed lighting, with thin and heavy fonts. |
| Let's create a terminal color scheme (Vocke) and Root Loops | Split the 16 slots into four neutrals and twelve accents. Equal HSL lightness is not equal perceived lightness; fixed chroma fails because each hue has a different gamut limit. Brights may be lighter, identical, or absent. Test with a foreground-on-background grid, not a swatch row. |
| How to choose colors for your CLI applications (Razzaghipour) | Programs assume things about slots. Every slot must be readable on the default background, bright slots must keep their hue, bright black must be faded but legible, and bold may be drawn as bright. |
| Color theory for terminal themes (Moltamp) and its sibling posts | One accent does most of the work. Red is the strongest signal, then yellow, then green; information hues are quietest. Comments recede. Chrome is quieter than content. Judge with real content, in daylight and at night. |

Two of the four articles give no numbers. Thresholds below are WCAG's where
one exists and are otherwise set from measurements of this palette and stated.

## Method

1. Measure every colour in OKLCH and CIELAB, with WCAG contrast.
2. Measure every pair of text colours as an OKLab distance, in full colour
   vision and under simulated deuteranopia, protanopia and tritanopia
   (Machado 2009, severity 1.0).
3. Measure the same things **as rendered**: capture real Ghostty text at the
   configured font, convert the capture to sRGB, and average the stroke pixels.
4. Repeat under a washed-out display (gamma ×0.82), a crushed one (×1.18) and
   Night Shift.
5. Form a hypothesis, test it, keep it only if the numbers and a capture agree.

Rendered text is paler than its hex: strokes at 14 pt cover about 70% of a
pixel. A colour that is 6.0:1 on paper renders at about 5.0:1, and distances
between colours shrink by about 12%. This is why the accents sit at 6:1 and
not at the 4.5:1 minimum.

## Scorecard

| # | Criterion | Now | Proposed |
|---|---|---|---|
| A1 | Body text at least 7:1 | 14.69:1, pass | unchanged |
| A2 | Every text slot at least 4.5:1 on paper | pass (4.60 to 8.69) | pass |
| A3 | Accents keep 4.5:1 on every tint that sits under code | **fail**: 3.87 on changed text, 4.49 on selection | pass: 4.53, 4.57 |
| B1 | Accent lightness banded, outliers justified | pass: five at L\* 40, red at 30 for a measured reason | pass: red and teal form a darker tier |
| B2 | Neutrals share one temperature | pass: all at hue 106 | unchanged |
| C1 | Any two text colours at least 0.09 apart | **fail**: green/teal 0.067, teal/grey 0.081 | pass: worst 0.097 |
| C1r | Same, as rendered | 0.059 | 0.087 |
| C2 | Any two accents at least 0.04 apart for colour-blind readers | **fail**: worst 0.012 | pass: worst 0.041 |
| C3 | Error and warning colours stay apart for colour-blind readers | normal slots pass (0.070); **bright slots fail** (0.020) | pass (0.046) |
| C4 | Diff tints at least 0.025 apart in every kind of colour vision | **fail**: 0.007 and 0.011 | pass: worst 0.028 |
| C5 | Worst pair under a washed, crushed or Night Shift display | 0.064 / 0.070 / 0.043 | 0.097 / 0.089 / 0.071 |
| D1 | All 16 slots readable as text on the default background | pass (slot 15 through Ghostty's contrast guard, captured) | unchanged |
| D2 | 289-cell foreground-on-background grid, as rendered | 286 cells at 3.8:1 or more; 3 under 3:1 | unchanged, see rejected idea 6 |
| D3 | Black on any accent background falls under the guard | pass, by 0.014 | pass, now checked |
| E1 | One interface accent | pass: blue | unchanged |
| E2 | Red reserved for trouble | pass: 0.7% of text pixels in the Go sample | unchanged |
| E3 | Colour is selective | pass: 61% of text pixels are ink or grey | unchanged |
| E4 | Red is the strongest signal | pass: 8.69:1, darkest accent | unchanged |

## Proposals, strongest first

### 1. Make teal darker and a little bluer

`#056872` → `#005770` (and bright cyan `#006877` → `#005674`).

Teal is the least distinct colour in the palette and the joint most-used
accent: types are 12.5% of text pixels in the Go sample, level with keywords.
It sits 0.067 from green (strings) and 0.081 from comment grey, where every
other pair is 0.097 or more. Teal is already at 98% of what sRGB can show at
its lightness, so it cannot be made more vivid. Lightness is the one free
axis: at 7.5:1 it separates from green, grey and blue at once.

| Measure | Now | Proposed |
|---|---|---|
| Teal on paper | 6.01:1 | 7.47:1 |
| Teal to green / grey / blue | 0.067 / 0.081 / 0.138 | 0.104 / 0.097 / 0.128 |
| Same, as rendered | 0.059 / 0.075 / 0.124 | 0.087 / 0.095 / 0.118 |
| Worst accent pair, colour-blind | 0.012 | 0.041 |
| Colour-blind warnings from the palette check | 4 | 0 |
| Worst pair under Night Shift | 0.043 | 0.071 |

Cost: types read a little heavier than keywords. Teal to blue shortens from
0.138 to 0.128.

### 2. Separate the diff add and delete tints by lightness as well as hue

Add `#D8E5DF` → `#D9F0E5`. Delete `#EDDFD8` → `#EDD9CF`. Change is unchanged.

The three tints share one lightness and differ only in a faint hue. For a
red-green colour-blind reader the add and delete tints are 0.011 to 0.013
apart, which is the same colour. For a tritan reader add and change are 0.007
apart. The proposal makes add lighter and greener and delete darker and
warmer, so lightness carries the difference when hue cannot.

| Pair, worst case over four kinds of vision | Now | Proposed |
|---|---|---|
| Add to delete | 0.011 | 0.037 |
| Add to change | 0.007 | 0.028 |
| Change to delete | 0.027 | 0.037 |
| Weakest accent on add / on delete | 4.93 / 4.92 | 5.34 / 4.70 |

Cost: the add tint is slightly more saturated (chroma 0.016 → 0.028).

### 3. Keep syntax colours readable on changed text and on a selection

Changed text `#BCCAE4` → `#C6DAFF`. Selection `#C9D9F5` → `#CBDBF6`.

The tint that marks changed words inside a changed line is dark enough that
every syntax colour on it drops to 3.9:1 (3.4 to 3.5 as rendered). The
selection misses 4.5:1 by 0.01 for ochre. With accents at 5.9:1 a tint can be
at most 1.31:1 darker than paper before a syntax colour on it fails AA. The
proposed tint stays inside that budget and gets its visibility from colour
instead of darkness.

| Measure | Now | Proposed |
|---|---|---|
| Weakest accent on changed text | 3.87:1 | 4.53:1 |
| Same, as rendered | 3.36 to 3.50 | 3.83 to 4.04 |
| Weakest accent on selection | 4.49:1 | 4.57:1 |
| Changed text against its line | 0.077 | 0.043 |

Cost: this one is a trade. The changed words stand out less from the changed
line (0.077 → 0.043). sRGB has no light blue that is both this light and more
saturated. Decline it if a strong word-level mark matters more than the
colour of the words.

### 4. Keep bright red and bright yellow apart for colour-blind readers

Bright yellow `#8A5100` → `#775200`. Bright red is unchanged.

Compilers and linters print errors in bright red and warnings in bright
yellow. For a deuteranope the two are 0.020 apart. Bright yellow had drifted
toward orange (hue 65, ochre is 79), which is the direction of red. The
proposal returns it to ochre's hue and makes it darker than bright red.

| Measure | Now | Proposed |
|---|---|---|
| Bright red to bright yellow, deuteranopia / protanopia | 0.020 / 0.057 | 0.046 / 0.046 |
| Same pair, full colour vision, as rendered | 0.114 | 0.139 |
| Bright yellow on paper | 5.95:1 | 6.48:1 |

A lighter bright red was tried first and scored higher, but black text on a
bright-red background then reached 2.61:1, above the 2.5:1 at which Ghostty
redraws unreadable text. It would have stayed black on red. The new check
caught it.

### 5. Turn the criteria into checks

`paper/check_palette.py` today fails only when two accents are almost the
same colour (0.01) and prints the rest as warnings. The proposal makes the
round 4 criteria hard failures:

- every pair of accents at least 0.04 apart under each colour-vision deficiency;
- every pair of text colours, grey included, at least 0.09 apart;
- every accent at least 4.5:1 on the selection and on each diff tint;
- the three diff tints at least 0.025 apart in every kind of colour vision;
- black on every accent under Ghostty's 2.5:1 guard.

The current palette fails 14 of these. The proposed palette passes all of
them. Eight mutations, one per proposed colour and one for the rejected
bright red, were each caught.

## Tested and rejected

1. **Lighten red into the accent band.** Solarized treated a darker red as a
   defect. Here red's darkness is what separates errors from warnings for a
   deuteranope: at 6.5:1 red and ochre are 0.008 apart, at today's 8.69:1
   they are 0.070 apart. Red stays.
2. **Move green toward yellow** to open the gap to teal. Any green yellower
   than today's drops red/green below 0.08 under deuteranopia and pulls green
   toward ochre for the same readers. Green stays.
3. **Raise the lightness of the low-chroma accents** to give them more
   colour. Green, ochre and teal are already at 98 to 100% of the sRGB gamut,
   and they cannot go lighter: below 5.88:1, black text on an accent
   background would rise above Ghostty's 2.5:1 guard and stay unreadable.
4. **Thicken the font** to carry more colour per stroke. Ink area rose 33%
   but stroke contrast rose 2% and distances between colours did not move.
5. **Shift teal's hue alone**, at the same lightness. Full-vision distance
   improved to 0.096, but the worst colour-blind pair only reached 0.020 and
   purple/teal fell from 0.047 to 0.031. Darkening does better on every count.
6. **Swap ANSI 7 and 8** so bright black is the fainter grey, as programs
   expect. It would fix the 3 weak grid cells but make bright-black text
   4.6:1 (3.8 as rendered), which is the pale text that round 3 removed.
7. **Lower body contrast** toward the 7 to 11:1 some authors recommend. The
   argument is halation of light text on dark; it does not transfer to dark
   text on paper, and nothing measured here improved.

## Seen, not proposed

- `nvim -d` and `vimdiff` tint lines that exist only in the old file green,
  because Vim calls them added in that buffer. Diffview and gitsigns are
  already corrected; plain diff mode is not.
- `gh pr view` renders Markdown with a dark-terminal style when it cannot
  detect the background; its pale greys are redrawn black by Ghostty's guard.

## What was not verified

- Colour-vision results are simulations, not tests with colour-blind readers.
- Display results are simulated transforms, not other monitors.
- The add/delete/change hunk in the prototype is real Ghostty text in the
  palette's colours, laid out like a gitsigns preview; Diffview itself was
  not captured. The `nvim -d` capture is real Neovim.
- The proposed checks exist only in the scratch patch.
