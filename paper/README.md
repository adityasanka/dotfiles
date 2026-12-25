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
| `paper/check_palette.py` | Ink on paper at least 7:1. ANSI 1 to 6, 9 to 14 and grey 8 at least 4.5:1 on paper. Accents and bright colours told apart under simulated protanopia, deuteranopia and tritanopia, and text colours with full colour vision. Accents readable on diff tints and the selection; diff tints told apart. | here |
| `paper/verify_ghostty.py` | Ghostty's own validation and its resolved config, with `XDG_CONFIG_HOME` pointed at the checkout so the config and theme come from here. Also that fonts, keybinds, window size and option-as-alt match `master`. | here |
| `paper/verify_nvim.sh` | Palette copy, highlight groups, syntax as drawn on a Go and a TypeScript file (with and without LSP semantic tokens), statusline, float borders, diagnostics, git signs, the groups of each plugin, stray colours outside the palette and startup messages, in a headless Neovim with an isolated config home. | here |
| `paper/verify_prompt.py` | Every colour the starship prompt uses is at least 4.5:1 on paper, and htop is set to its Light Terminal scheme. | here |
| `paper/verify_tmux.py` | Options, key bindings against `origin/master`, and the status line, borders, badges, modes, menu and popup as drawn by a throwaway tmux server. | here |

Run everything with `paper/verify.sh`, or name the ones you want: `paper/verify.sh palette ghostty`. A new verify command is picked up when it is named `verify_<tool>.<ext>` and is executable.

`paper/verify_nvim.sh` copies the installed plugins and Treesitter parsers to `$TMPDIR/paper-nvim` on its first run and works on that copy. It downloads nothing. Update checks, tool installers and linters are stubbed (`paper/nvim/isolate.lua`). Where Neovim has no plugins installed, it prints `SKIP` lines and checks the colourscheme alone.

### What the colour-vision check does and does not promise

Six accents of near-equal lightness sit close together for a dichromat, so the check measures every pair under simulated protanopia, deuteranopia and tritanopia. It fails if any two accents, or any two bright colours, come closer than an OKLab distance of 0.04, or if red and green, the pair that carries meaning on its own in diffs and test results, come closer than 0.08. The three diff tints must stay 0.025 apart under every kind of vision. These are simulations of full dichromacy, not tests with people, and 0.04 is a small step: still pair a colour with a glyph, a word or a position where it carries meaning.

### What else the palette check holds

- Any two text colours, grey 8 included, are at least 0.09 apart with full colour vision.
- Every accent keeps 4.5:1 on the diff tints, the changed-text tint and the selection.
- Black on every accent, bright colour and grey 8 stays under 2.5:1, so Ghostty's `minimum-contrast` redraws it in white.

## The agent loop

1. Implement the change in a branch cut from `paper-theme`.
2. Run the verify command for the tool.
3. Fix every reported failure and run it again.
4. Stop when it passes. After 10 rounds without a pass, stop and comment on the issue with the failures that remain.

Where a criterion cannot be checked by a script, use computer use: open an isolated Ghostty window with the checkout's config, reproduce the scene, take a screenshot and compare it with the image in `reference/`. The reference images were drawn with a fallback font and without icons, so compare colour, layout and proportion, not letterforms. The real config keeps its Nerd Font glyphs.

`paper/shot.sh` does the mechanical part: it opens an isolated Ghostty window on the checkout's config, runs a command in it, saves a picture of that one window and closes it.

```sh
paper/shot.sh /tmp/colortest.png                 # the colour test, paper/colortest.sh
paper/shot.sh /tmp/scene.png 6 nvim some/file.go  # any other scene
```

Two more helpers set up scenes: `paper/nvim.sh` opens Neovim on the checkout's config with the verify isolation, and `paper/scene.sh` starts the full stack (tmux with Neovim in one pane and the colour test in another) on a private tmux socket.

```sh
paper/shot.sh /tmp/full.png 10 "$PWD/paper/scene.sh"
tmux -L paper-scene kill-server
```

Ghostty finds the config and the `Paper` theme through `XDG_CONFIG_HOME`, so that is the isolation: `--config-file` alone would still look for the theme under `~/.config`. Pictures worth keeping go in `screenshots/`.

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
