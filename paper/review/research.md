# Light-theme terminal setup: evaluation criteria and community patterns

Contrast ratios marked † are my WCAG 2 calculations from published hex values. Criteria marked (J) are design judgement drawn from the linked source, not a rule it states.

## (a) Evaluation criteria

**Legibility**
1. **Body text ≥ 4.5:1; aim for 7:1.** WCAG AA minimum; Modus targets AAA. [WCAG](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html), [Modus](https://github.com/protesilaos/modus-themes/blob/main/doc/modus-themes.org)
2. **Body text ≥ Lc 75, ideally Lc 90 (APCA).** Lc 60 is the floor for other content text, Lc 30 for placeholder or disabled text. APCA is still beta. [APCA](https://github.com/Myndex/SAPC-APCA/blob/master/documentation/WhyAPCA.md)
3. **Comments are quieter but readable.** (J) Useful comments deserve emphasis; only disabled code should fade. [Tonsky](https://tonsky.me/blog/syntax-highlighting/)
4. **Yellow, orange and green text is checked individually.** (J) Vivid hues lose contrast on white. [Tonsky](https://tonsky.me/blog/syntax-highlighting/)
5. **Few accents, each with one memorable meaning.** Too many colours become noise. [Tonsky](https://tonsky.me/blog/syntax-highlighting/)
6. **Colour is never the only signal.** Pair it with a letter, icon or weight (mode, errors, active window). [WCAG 1.4.1](https://www.w3.org/WAI/WCAG22/Understanding/use-of-color.html)

**Chrome**

7. **Bar background is a near-background tint, not an inverse slab.** (J) Most light themes below do this. [Catppuccin](https://github.com/catppuccin/nvim/blob/main/lua/catppuccin/utils/lualine.lua)
8. **At most one or two filled blocks per bar.** (J) Rosé Pine's alt theme needs none. [rose-pine-alt](https://github.com/rose-pine/neovim/blob/main/lua/lualine/themes/rose-pine-alt.lua)
9. **Text on filled blocks passes contrast too.** Popular themes fail this (see Neovim). [WCAG](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html)
10. **Hierarchy uses neutral steps and weight before hue.** Flexoki defines three text and three border tiers; Zenbones uses contrast and font variation. [Flexoki](https://stephango.com/flexoki), [Zenbones](https://github.com/zenbones-theme/zenbones.nvim)
11. **Separators earn their place.** (J) Tufte: erase non-data-ink; "1+1 = 3 or more" warns that adjacent marks create extra ones. [Tufte notes](https://faculty.cc.gatech.edu/~stasko/7450/13/Notes/tufte.pdf)

**Information**

12. **Mode is visible at a glance.** System status should always be clear. [NN/g](https://www.nngroup.com/articles/ten-usability-heuristics/)
13. **Rarely needed fields are hidden.** (J) Irrelevant information competes with relevant; encoding and fileformat are candidates. [NN/g](https://www.nngroup.com/articles/ten-usability-heuristics/)
14. **Conditional items appear only when true.** LazyVim gates macro, debugger and update items. [LazyVim](https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/plugins/ui.lua)
15. **Bars degrade gracefully when narrow.** mini.statusline sets a truncation width per section. [mini](https://github.com/echasnovski/mini.statusline)

**Cross-layer**

16. **Each fact has one owner.** (J) Applies "erase redundant data-ink" to branch, time, path and mode. [Tufte notes](https://faculty.cc.gatech.edu/~stasko/7450/13/Notes/tufte.pdf)
17. **Scope matches layer.** (J) tmux: session and windows. Editor: buffer. Prompt: cwd and last command.
18. **The same hue means the same thing everywhere.** Internal consistency reduces cognitive load. [NN/g](https://www.nngroup.com/articles/ten-usability-heuristics/)
19. **Stacked bars do not compete.** (J) Separate, merge or mute them. [vim-tpipeline](https://github.com/vimpostor/vim-tpipeline)

**Typography and window**

20. **Effective line height is about 1.3–1.5.** (J) VS Code defaults to 1.5× on macOS, 1.35× elsewhere. [Source](https://github.com/microsoft/vscode/blob/main/src/vs/editor/common/config/fontInfo.ts)
21. **Text is not too small.** Light mode's advantage grows as text shrinks, but APCA's Lc 90 use case still starts at 14px. [NN/g](https://www.nngroup.com/articles/dark-mode/), [APCA](https://github.com/Myndex/SAPC-APCA/blob/master/documentation/WhyAPCA.md)
22. **Padding is deliberate, balanced and colour-matched.** Leftover pixels otherwise collect at the right and bottom. [Ghostty](https://github.com/ghostty-org/ghostty/blob/main/src/config/Config.zig)

## (b) Community patterns

### Neovim statuslines

**Layouts**
- **[lualine default](https://github.com/nvim-lualine/lualine.nvim):** `mode | branch diff diagnostics | filename … encoding fileformat filetype | progress | location`. Fill strength falls from the outer sections inward.
- **[evil_lualine](https://github.com/nvim-lualine/lualine.nvim/blob/master/examples/evil_lualine.lua):** one flat bar. Every section is emptied except c and x, and separators are `''`. Mode is a coloured icon, and git and diagnostics are coloured text. Thin `▊` marks cap both ends.
- **[bubbles](https://github.com/nvim-lualine/lualine.nvim/blob/master/examples/bubbles.lua):** rounded pills at both ends with no fill in the middle. Shows only mode, filename, branch, filetype, progress and location.
- **[slanted-gaps](https://github.com/nvim-lualine/lualine.nvim/blob/master/examples/slanted-gaps.lua):** many slanted blocks on a near-white bar. Errors and warnings are filled red and orange. The loudest of the three examples.
- **[mini.statusline](https://github.com/echasnovski/mini.statusline):** mode, dev info, filename, file info, location. Four highlight groups; mode colour repeats at both ends.
- **[LazyVim](https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/plugins/ui.lua):** branch alone in b; root, diagnostics and path in c; diff on the right; clock in z. Sets `laststatus=3` and `showmode=false`.
- **[AstroNvim](https://github.com/AstroNvim/AstroNvim/blob/main/lua/astronvim/plugins/heirline.lua) (heirline):** single `bg` with a mode component at each end; branch, file, diff and diagnostics on the left; LSP, treesitter and position on the right.
- **[NvChad](https://github.com/NvChad/ui):** ships default, vscode, vscode_colored and minimal themes, with default, round, block or arrow separators.

**Light themes: bar fill and mode block**

| Theme | Bar | Mode indicator |
|---|---|---|
| [Rosé Pine Dawn](https://github.com/rose-pine/neovim/blob/main/lua/lualine/themes/rose-pine.lua) | `surface`, 1.05:1 against base† | Filled accent, bold; normal mode is only 2.6:1† |
| [Rosé Pine alt](https://github.com/rose-pine/neovim/blob/main/lua/lualine/themes/rose-pine-alt.lua) | `surface` throughout | Bold coloured text, no fill; normal mode 2.74:1† |
| [Catppuccin Latte](https://github.com/catppuccin/nvim/blob/main/lua/catppuccin/utils/lualine.lua) | `mantle`, 1.08:1† | Filled blue, 4.04:1† |
| [Zenbones light](https://github.com/zenbones-theme/zenbones.nvim/blob/main/lua/lualine/themes/zenbones_light_default.lua) | `#DDD6D3` | **Pale** tint with dark text, e.g. insert `#A9BED1`; 3.7–4.3:1† for normal and insert |
| [GitHub](https://github.com/projekt0n/github-nvim-theme/blob/main/lua/github-theme/util/lualine.lua) | 1% accent blend | Filled accent; b is a 20% blend |
| [Solarized Light](https://github.com/nvim-lualine/lualine.nvim/blob/master/lua/lualine/themes/solarized_light.lua) | `#eee8d5`, 1.14:1† | Filled accent, plus a dark slate b block |
| [Everforest](https://github.com/sainnhe/everforest/blob/master/lua/lualine/themes/everforest.lua) | `bg1` | Filled accent; b is neutral `bg3` |
| [Modus Operandi](https://github.com/protesilaos/modus-themes/blob/main/modus-themes.el) (Emacs) | Grey `#c8c8c8` with `#5a5a5a` border | n/a |

The common pattern is a barely tinted bar, a slightly darker b section and one saturated mode block. Zenbones and Rosé Pine alt show how to drop the saturated block, though both need darker text to reach 4.5:1.

**Base palette contrast†:** body text is 8.7 (Dawn), 7.1 (Latte) and 18.6 (Flexoki), but only 4.1 for Solarized. Quiet tiers are lower: Dawn `subtle`, used for comments, is 4.0; Flexoki `tx-3`, suggested for comments, is 2.0. Dawn gold is 2.05 and Latte yellow 2.3.

**Bar count**
- `laststatus=3` gives one full-width bar, suited to information that does not vary by window. [Neovim 0.7](https://neovim.io/news/2022/04/)
- `cmdheight=0` is still documented as experimental. [options.txt](https://github.com/neovim/neovim/blob/master/runtime/doc/options.txt) Heirline's cookbook adds search count, macro and showcmd components to replace what it hides. [Cookbook](https://github.com/rebelot/heirline.nvim/blob/master/cookbook.md)
- [incline.nvim](https://github.com/b0o/incline.nvim) provides floating per-window filename labels alongside a global bar.

### tmux
- **[Stock tmux](https://github.com/tmux/tmux/blob/master/options-table.c):** bottom, full green bar.
- **[rose-pine/tmux](https://github.com/rose-pine/tmux):** bar uses the terminal's `base` colour; the current window changes text colour only (gold, 2.05:1 on Dawn†). `@rose_pine_only_windows 'on'` strips it to windows.
- **[catppuccin/tmux](https://github.com/catppuccin/tmux):** windows are a coloured number chip plus title; basic, rounded, slanted or none. `@catppuccin_status_background "none"` blends the bar into the terminal. Latte can follow tmux 3.6's `client-light-theme` hook.
- **[minimal-tmux-status](https://github.com/niksingh710/minimal-tmux-status):** `bg=default`, centred windows, one filled current window, session name on the right, and a label that fills when the prefix is pressed.
- **[Flexoki Light](https://github.com/kepano/flexoki/blob/main/tmux/flexoki-light.tmuxtheme):** inactive windows are muted on `bg-2`; the current one takes the paper colour, like a real tab. Its filled session, path and date blocks are only 3.0–3.5:1†.
- **[gpakosz/.tmux](https://github.com/gpakosz/.tmux):** information-dense: session, uptime, battery, time, date, user and host, with yellow, pink, green and red blocks.
- **[tokyo-night-tmux](https://github.com/janoamaral/tokyo-night-tmux):** has a Day variant; git, network, battery and music widgets are opt-in.
- **[fatih's light config](https://github.com/fatih/dotfiles/blob/main/tmux-light.conf):** `status-position top`, tan bar, one green current window.
- **Counter-example:** [Zenbones' light tmux extra](https://github.com/zenbones-theme/zenbones.nvim/blob/main/extras/tmux/zenbones_light.tmux) puts `#88507D` on a dark `#2C363C` bar: an inverse slab at 2.05:1†.

**Avoiding duplication:** [vim-tpipeline](https://github.com/vimpostor/vim-tpipeline) moves the editor statusline into tmux's unused space, leaving one bar.

### Starship
The [default format](https://github.com/starship/starship/blob/master/docs/config/README.md) puts directory first, then git branch and status, then language versions. `time` is off by default, paths truncate to three folders and to the repo root, and `add_newline = true` separates prompts with space instead of colour. Because the prompt already shows branch and directory, repeating them in tmux is the easiest redundancy to cut (J).

### Ghostty
From the [config source](https://github.com/ghostty-org/ghostty/blob/main/src/config/Config.zig):
- `adjust-cell-height` keeps text vertically centred and scales Powerline glyphs. The cursor keeps its size; use `adjust-cursor-height`.
- `window-padding-x` defaults to 2pt. `window-padding-balance = true` caps top padding; `equal` does not.
- `window-padding-color = extend` continues the nearest cell colour to the window edge, so tinted bars do not float.
- `minimum-contrast`: the docs suggest 3 or more to avoid hard-to-read text, but higher values push colours to black or white.
- `macos-titlebar-style` defaults to `transparent`, which takes the background colour. `tabs` and `hidden` are common in dotfiles.
- Shell integration makes the cursor a bar at the prompt.

**Values in use:** in 36 public dotfiles using percentages, `adjust-cell-height` ranged from 1% to 100%, with a median of 20%. Where set, horizontal padding was most often 8 or 10. This is a convenience sample from GitHub search, mostly dark themes.

**Berkeley Mono examples:** [15% at 14pt](https://github.com/iheanyi/dotfiles/blob/894f6df956fdc939da56b7a4b8abba363eb7c381/ghostty/config), [20% at 14pt](https://github.com/timoclsn/dotfiles/blob/e59e299bdbf0fe7f8fde804bfaa40a00546d2d00/ghostty/config), [25% at 16pt](https://github.com/oem/dotfiles/blob/e65447acb22c79f3ef0bdf59c36d32f146686c9b/ghostty/.config/ghostty/config), [1%, SemiCondensed](https://github.com/Kamyil/.dotfiles/blob/d644802d842993740ab042d0b2fb2d38d63bbd46/ghostty/config).

## (c) Not verified
- No official Berkeley Mono line-height advice found. Its built-in line height is unknown to me, so a percentage cannot be converted to a ratio without measuring.
- No study found that sets an optimal line height for code. The 1.3–1.5 range is convention.
- Halation: no source found for light backgrounds. NN/g and the APCA page do not use the term.
- No source states why people put tmux on top; separating it from the editor bar is inference.
- Tufte's principles concern charts. Applying them to terminal chrome is my extension, and their empirical support is [debated](https://info3312.infosci.cornell.edu/slides/14-tuftes-world-live.html).
- Looks are described from config source, not screenshots. Feline and Flexoki's Neovim statuslines were not reviewed.
- How common `cmdheight=0` or hidden statuslines are was not measured.
