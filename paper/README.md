# Paper

Paper is a light terminal theme for Ghostty, Neovim and tmux, set in Berkeley Mono. This directory holds what the theme's tooling shares. It is not a stow package: nothing here is linked into the home directory.

| Path | What it is |
|---|---|
| `palette.json` | The palette. The only place the colours are defined as data; every verify command reads it. |
| `check_palette.py` | Palette check: contrast and colour-vision checks on `palette.json`. |
| `verify_nvim.sh` | Neovim check. `nvim/` holds the two Lua files it runs, `samples/` the source files it opens. |
| `verify.sh` | Runs the palette check and every `verify_*` command in this directory. |
| `reference/` | The design canvas screens, exported as images. |

## Verify commands

Each command prints one line per failed expectation (what, expected, actual) and exits non-zero if anything failed. All of them run from a checkout with tools already on the machine, and none reads or writes the live config in the home directory.

| Command | Checks | Status |
|---|---|---|
| `paper/check_palette.py` | Ink on paper at least 7:1. ANSI 1 to 6, 9 to 14 and grey 8 at least 4.5:1 on paper. Accents told apart under simulated protanopia, deuteranopia and tritanopia. | here |
| `paper/verify_ghostty.*` | Ghostty's resolved config, loaded from the checkout with default files disabled. | to come |
| `paper/verify_nvim.sh` | Palette copy, highlight groups, syntax as drawn on a Go and a TypeScript file (with and without LSP semantic tokens), statusline and startup messages, in a headless Neovim with an isolated config home. | here |
| `paper/verify_tmux.*` | Options and the rendered status line of a throwaway tmux server. | to come |

Run everything with `paper/verify.sh`, or name the ones you want: `paper/verify.sh palette ghostty`. A new verify command is picked up when it is named `verify_<tool>.<ext>` and is executable.

`paper/verify_nvim.sh` copies the installed plugins and Treesitter parsers to `$TMPDIR/paper-nvim` on its first run and works on that copy. It downloads nothing. Update checks, tool installers and linters are stubbed (`paper/nvim/isolate.lua`). Where Neovim has no plugins installed, it prints `SKIP` lines and checks the colourscheme alone.

### What the colour-vision check does and does not promise

Six accents of near-equal lightness cannot all stay far apart for a dichromat. The check fails if any two accents collapse to the same colour (OKLab distance under 0.01), or if red and green, the pair that carries meaning on its own in diffs and test results, come closer than 0.08. Other pairs closer than 0.04 are printed as `WARN` lines and do not fail. On the current palette those are red against ochre under deuteranopia, and green and blue against teal under tritanopia. So never let one of those pairs be the only signal: pair the colour with a glyph, a word or a position.

## The agent loop

1. Implement the change in a branch cut from `paper-theme`.
2. Run the verify command for the tool.
3. Fix every reported failure and run it again.
4. Stop when it passes. After 10 rounds without a pass, stop and comment on the issue with the failures that remain.

Where a criterion cannot be checked by a script, use computer use: open an isolated Ghostty window with the checkout's config, reproduce the scene, take a screenshot and compare it with the image in `reference/`. The reference images were drawn with a fallback font and without icons, so compare colour, layout and proportion, not letterforms. The real config keeps its Nerd Font glyphs.

An isolated Ghostty window:

```sh
open -na Ghostty --args --config-default-files=false --config-file="$PWD/ghostty/.config/ghostty/config"
```

## Reference images

| Image | Screen |
|---|---|
| `reference/palette.png` | Foundations: palette |
| `reference/readability-scorecard.png` | Foundations: readability scorecard |
| `reference/ghostty-choices.png` | Ghostty: choices and settings |
| `reference/neovim-go.png` | Neovim: Go |
| `reference/neovim-typescript.png` | Neovim: TypeScript |
| `reference/neovim-picker.png` | Neovim: picker (live grep) |
| `reference/neovim-completion.png` | Neovim: completion |
| `reference/neovim-diagnostics-trouble.png` | Neovim: diagnostics and Trouble |
| `reference/neovim-diffview.png` | Neovim: Diffview |
| `reference/neovim-oil-whichkey.png` | Neovim: Oil and which-key |
| `reference/neovim-split-markdown.png` | Neovim: split with Markdown |
| `reference/neovim-choices.png` | Neovim: choices |
| `reference/tmux-panes.png` | tmux: panes |
| `reference/tmux-popup-copy-mode.png` | tmux: popup and copy mode |
| `reference/tmux-choices.png` | tmux: choices |
| `reference/claude-code.png` | Claude Code |
| `reference/htop.png` | htop |

On the three choice sheets the variant that was not chosen is faded.
