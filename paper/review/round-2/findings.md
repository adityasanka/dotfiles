# Paper terminal theme: review findings

"Tested" means I ran the proposed value in a throwaway config and captured it. Captures are in this directory unless a path is given. Coordinates are in the 1600px `-s` files. Ratios are WCAG 2, from `check_palette.contrast`.

## Ranked findings

### 1. Raise Ghostty's minimum contrast so coloured badges can be read
**High. ghostty / palette.** `a2-s.png` y=660-730.
- **Wrong:** ANSI 7 is a dark grey (`#70706B`) and `minimum-contrast = 1.1` rescues almost nothing. White on green, yellow, blue, magenta or cyan is 1.29-1.31:1, and on red 1.89:1. Black on colours is 2.45-2.49:1, and on red 1.69:1. These are the usual FAIL / PASS / WARN badges of test runners and linters, so the most important word in the output vanishes.
- **Change:** `ghostty/config`: `minimum-contrast = 2.5` (was 1.1). In `paper/groups.lua`, also set `NonText`, `Whitespace` and `SpecialKey` to `c.ghost` `#8C8C87` (was `c.pale` `#C6C6C0`).
- **Before / after:** ` PASS ` on `#006C4C`: text `#70706B` -> white. ` WARN ` on `#7E5800`: text `#222222` -> white.
- **Tested:** `cmp-contrast.png`, `nv-mc25-s.png`. Every coloured badge becomes white. Pale box-drawing borders are not affected.
- **Trade-off:** without the NonText change, the wrap mark `↪` (1.58:1) turns black; the ghost value for it is calculated (3.12:1), not captured. Ghost text on the selection (2.37:1) or on changed diff text (2.04:1) will also turn black. Black on ANSI white stays at 3.20:1.

### 2. Style tmux bell and activity windows as text
**High. tmux.** `bell-s.png`, windows 3 and 8.
- **Wrong:** `window-status-bell-style` and `window-status-activity-style` are unset, so tmux's default `reverse` applies. A bell paints a solid `#5C5C58` block, the loudest thing on the bar, against the "no filled blocks" rule. `monitor-bell` is on by default, so this happens in normal use. Activity only shows if `monitor-activity` is turned on (I turned it on for the capture).
- **Change:**
  ```
  setw -g window-status-bell-style "bg=#{@paper_tint},fg=#{@paper_red},bold"
  setw -g window-status-activity-style "bg=#{@paper_tint},fg=#{@paper_ink}"
  setw -g window-status-format " #I #W#{?window_bell_flag,!,} "
  ```
- **Before:** ` 1 demo   2 src  [ 5 build ]` (block). **After:** ` 1 demo   2 src   5 build! ` with `5 build!` bold `#8A1A0A`, no fill.
- **Tested:** `prop-tmux-s.png`.
- **Trade-off:** the `!` moves later windows by one column until the bell is seen.

### 3. Sort diagnostics by severity
**High. nvim.** `nv-diagorder-s.png` line 16; also `nvim/10-hover-trouble-s.png` line 17.
- **Wrong:** `vim.diagnostic.config` (`linting.lua`) does not set `severity_sort`. With an error and a hint on one line the gutter shows a teal `H`; with a warning and a hint it also shows `H`. In `nv-diag-s.png` the reverse happens: `E` in the gutter but a teal squiggle under the error. The gutter can hide an error.
- **Change:** add `severity_sort = true` to that `vim.diagnostic.config({ ... })` call.
- **Before:** `H  16      }`. **After:** `E  16      }` with a red `#8A1A0A` squiggle.
- **Tested:** `prop-diag-s.png`. **Trade-off:** none.

### 4. Show the file name first in the picker
**High. nvim.** `nv-picker-now-s.png`, `nvim/4-picker-s.png`.
- **Wrong:** long paths are cut on the right, which removes the file name: `./internal/services/knowledge/indexing/pipelines/incremental_reindex_w`. Every row starts with a useless `./`. The preview title says `Grep Preview` in Find Files. `path_display = { "smart" }` also shows inconsistent prefixes (`./src/sample.ts` next to `../src/sample.go`).
- **Change:** in `telescope.setup` defaults: `path_display = { "filename_first" }` and `dynamic_preview_title = true`.
- **Before:** `> ./internal/services/knowledge/indexing/pipelines/incremental_reindex_w`
- **After:** `> incremental_reindex_worker.go ./internal/services/knowledge/indexing/p`, directory in grey `#5C5C58` on unselected rows. Preview title: the file path.
- **Tested:** `prop-picker-s.png`.
- **Trade-off:** directories no longer line up in a column, and root files show a stray ` .`. To remove `./` as well, pass `find_command = { "rg", "--files", "--hidden", "--color", "never" }` (not tested).

### 5. Keep search matches highlighted
**Medium. nvim / cross-layer.** `nv-search-s.png`, `nv-searching-s.png`.
- **Wrong:** `hlsearch = false`. After `/links<CR>n` the command line says `[2/7]` and nothing in the text is marked. While typing, only the current match is marked, so the `Search` colour `#DED6C2` never appears for a search. tmux copy mode marks all matches (`copy2-s.png`), so the layers disagree. The existing `<leader>nh` ("Clear search highlights") has nothing to clear.
- **Change:** `opt.hlsearch = true` in `core/options.lua`. Current match: `#F6F6F3` on `#7E5800`. Others: `#222222` on `#DED6C2`.
- **Tested:** `prop-diag-s.png`. **Trade-off:** marks stay until `<leader>nh`. If `false` was deliberate, this is a preference to confirm.

### 6. Name tmux windows after their directory
**Medium. tmux.** `names-s.png`.
- **Wrong:** only `allow-rename` is off; `automatic-rename` is still on with tmux's default format. Three shells in three directories read `2 zsh   3 zsh   4 zsh`. Entering copy mode renames the window to `[tmux]`, which repeats COPY and shifts the list.
- **Change:**
  ```
  setw -g automatic-rename-format "#{?#{m/r:^-?(zsh|bash|sh|fish)$,#{pane_current_command}},#{b:pane_current_path},#{pane_current_command}}"
  ```
- **Before:** ` 1 [tmux]   2 zsh   3 zsh   4 zsh `. **After:** ` 1 demo   2 src   3 docs   4 components `.
- **Tested:** `prop-tmux-s.png` (not in copy mode; the format has no copy-mode branch).
- **Trade-off:** the name repeats the prompt's directory for the current window, but it is the only label for the others. Two editors still both read `nvim`.

### 7. Draw the whole active pane border in blue, with an arrow
**Medium. tmux.** `names-s.png`, `copy2-s.png`, `full-s.png`.
- **Wrong:** with two panes, tmux's default `pane-border-indicators colour` paints half the divider: top half blue means left, bottom half means right. That is a code to learn, and it looks like a rendering fault. When Neovim or a program hides the cursor, it is the only focus cue.
- **Change:** `setw -g pane-border-indicators arrows`.
- **Before:** `│` blue for the top half, `#C6C6C0` below. **After:** `│` blue `#2759BC` for the full height, with `←` or `→` on its second row pointing at the active pane.
- **Tested:** `prop-tmux-s.png`. `both` is worse (`ind-both-s.png`): it keeps the half line and can draw the arrow in pale grey.
- **Trade-off:** one small gap in the line at the arrow.

### 8. Stop the statusline from jumping
**Medium. nvim.** `nv-cmd-s.png`, `nvim/1-diagnostics-s.png`, `nvim/10-hover-trouble-s.png`.
- **Wrong:** the mode word sets the position of the path. It starts at x=97 in NORMAL, 107 in COMMAND and 126 in O-PENDING, so it moves on every `:` and flickers on every `d`, `y` or `c`. On the right, `1:1` -> `15:2` moves the branch.
- **Change** in `status-line.lua`:
  ```lua
  lualine_a = { { "mode", fmt = function(m)
    m = ({ ["O-PENDING"] = "NORMAL", TERMINAL = "TERM" })[m] or m
    return ("%-7s"):format(m)
  end } },
  lualine_z = { "%8(%l:%c%)", "progress" },
  ```
- **Before:** ` NORMAL  src/sample.go` / ` COMMAND  src/sample.go` / ` O-PENDING  src/sample.go`
- **After:** ` NORMAL   src/sample.go` / ` COMMAND  src/sample.go` / ` NORMAL   src/sample.go`; right side `feature/reindex       1:1  Top` / `feature/reindex      15:1  50%`
- **Tested:** `cmp-bars.png` rows 2-3.
- **Trade-off:** one more space after NORMAL, and a wider gap before short positions. Operator-pending is still shown by `d` in the command line. `V-REPLACE` still overflows.

### 9. Replace Neovim's default tab line
**Medium. nvim.** `nvim/11-diffview-s.png` y=12.
- **Wrong:** opening a diff shows ` sample.go  3 d///p/0/DiffviewFilePanel` and an `X`. The `3` is a window count but reads as a tab number, and the path is an internal buffer name. It sits right under the tmux bar in the same style.
- **Change:** set `vim.o.tabline` to a function that prints ` <tab number> <name> ` per tab, one space apart. Name = `Diff` if any window's filetype starts with `Diffview`, else the current file's basename, else `[No Name]`. Selected: `TabLineSel` (bold blue on tint). Others: `TabLine` (grey on tint). No `X`. Working code: `run/prop-tabline.lua`.
- **Before:** ` sample.go  3 d///p/0/DiffviewFilePanel                X`. **After:** ` 1 sample.go   2 Diff `.
- **Tested:** `cmp-bars.png` row 4. **Trade-off:** a few lines of code to own; no mouse close button.

### 10. Give titles on tmux menus and popups readable text
**Medium. tmux.** `menu-s.png`, `popup-s.png`, `tree-s.png`.
- **Wrong:** titles take the border colour `#C6C6C0`: 1.72:1 on white, 1.58:1 on paper. `Window`, ` log ` and `1 (sort: index) (view: preview)` are close to invisible, while Neovim's float titles are bold ink.
- **Change:** finding 1 fixes this: Ghostty lifts the title text and leaves the lines pale. If finding 1 is not taken, set the style in the title for your own menus and popups: `-T "#[fg=#222222,bold] log "` (not tested).
- **Before:** `┌── log ──┐` all `#C6C6C0`. **After:** the same, with `log` in black.
- **Tested:** `menu-mc25-s.png` (menu only). **Trade-off:** the lifted title is pure black, not ink.

### 11. Make faint text easier to read
**Medium. ghostty.** `a2-s.png` y=743-767.
- **Wrong:** `faint-opacity = 0.65`. Darkest rendered pixels: faint ink `#9C9C9A` 2.54:1, faint red 2.36:1, faint yellow 2.19:1, faint grey 2.20:1. Command-line tools use faint for hints and secondary text that people do read.
- **Change:** `faint-opacity = 0.8`. Measured after: ink `#7B7B79` 3.92:1, yellow 2.98:1, grey 3.03:1.
- **Tested:** `prop-prompt-s.png`. **Trade-off:** faint is less distinct from normal text, though still clearly lighter.

### 12. Mark a failed command with more than colour
**Medium. prompt.** `prompt-s.png` y=1026, `zoom-details.png`.
- **Wrong:** success and failure differ only in the hue of a glyph about 9x9pt (18x18px at 2x). `#8A1A0A` and `#006C4C` are both dark; under simulated deuteranopia their OKLab distance is 0.081, just over the repo's own 0.08 floor. WCAG 1.4.1 asks for a second cue.
- **Change:** `error_symbol = "[⌘](bold bright-red underline)"`. Success stays `[⌘](green)`.
- **Before:** `⌘` in `#8A1A0A`. **After:** bold `⌘` in `#B81B00` with a thin underline. No exit code, same glyph.
- **Tested:** `cmp-bars.png` row 1. **Trade-off:** slightly less plain, only after a failure.

### 13. Give the tmux prefix its own word
**Low. tmux.** `copy2-s.png`.
- **Wrong:** holding the prefix turns the session name bold ochre, the same style as COPY. With both on, `COPY   SYNC   wiki` has two ochre words with unrelated meanings, and nothing says "prefix".
- **Change:** put this first in `status-right` and drop the `client_prefix` condition from `#S`: `#{?client_prefix,#[fg=#{@paper_blue} bold] ^A #[default] ,}`
- **Before:** `COPY   wiki   23:12` (`wiki` bold ochre). **After:** `^A   COPY   wiki   23:12` (`^A` bold blue, `wiki` always ink).
- **Not tested.** **Trade-off:** in a narrow window the window list loses five columns while the prefix is held.

### 14. Put a full space between icons and labels
**Low. nvim.** `zoom-details.png`.
- **Wrong:** Ghostty draws these icons two cells wide, over the space that follows. Labels nearly touch: `Ttreport`, `[T]xml~`, `TS./sample.ts`, and which-key's telescope icon against `Find files`.
- **Change:** in blink: `appearance = { nerd_font_variant = "normal" }`. In which-key, `icons = { mappings = false }` drops nine copies of the same telescope icon (not tested).
- **Before:** `Ttreport`. **After:** `Tt report`.
- **Tested:** `cmp-blink.png` (blink only). **Trade-off:** menus one cell wider. I found no Telescope option for this.

### 15. Hide the cursor position where there is no file
**Low. nvim.** `nvim/4-picker-s.png`, `nvim/11-diffview-s.png`, `nvim/14-start-s.png`.
- **Wrong:** the picker shows `1:3  Top`, the start screen `13:62  65%`, Diffview's panel `DiffviewFilePanel ... 5:1  83%`. None of it means anything there.
- **Change:** give both `lualine_z` components `cond = function() return vim.bo.buftype == "" or vim.bo.buftype == "help" end`, and return `Diff` for `DiffviewFilePanel` in `core/file_path.lua`.
- **Before:** ` NORMAL                claude/a-rather-long-branch-name  13:62  65% `. **After:** ` NORMAL                claude/a-rather-long-branch-name `.
- **Not tested.** **Trade-off:** the branch sits further right in those views.

## Working well, leave alone
- **Text contrast:** ink 14.69:1, accents 5.9-8.7:1, comment grey 6.20:1 on paper; accents at least 5.1:1 on the bar tint.
- **The flat bars:** one tint, active item in bold blue, quiet rest. The hierarchy is clear without fills.
- **Syntax:** calls in ink and definitions in bold blue give good scanning with few colours.
- **Path shortening:** the file name survives at 80 columns.
- **tmux at 80 columns with nine windows:** the active window stays visible and `<` `>` mark the overflow.
- **State words** COPY / ZOOM / SYNC: they appear only when true, and are words as well as colours.
- **Splits:** bold against grey file labels, and a cursor line only in the focused split.
- **White floats with pale borders**, the visual selection that keeps syntax colours, and the `E1 W1` letters.
- **Git output** (`diff`, `log`, `status`) and `ls` colours read well.
- **The prompt:** calm, and the branch is easy to skip.

## Smaller things seen, not worth a finding
- A wrapped line in a diff has an uncoloured notch at `↪` (`nvim/11-diffview-s.png`, x=1120 y=484).
- which-key leaves one uncovered row above the statusline (`nvim/7-whichkey-s.png`, y=1050).
- Strings (`#006C4C`) and types (`#056872`) are close: OKLab 0.067, and 0.012 under tritanopia. Quotes tell them apart.
- In a subdirectory the prompt shows `demo/src/components`, not only the current directory's name. If the name alone is wanted: `truncation_length = 1` and `truncate_to_repo = false` under `[directory]` (not tested).

## Not verified
- A narrow Ghostty window: `window-width = 80` did not take effect in my run. tmux at 80 columns was checked as text only.
- Ghostty's own search colours (default yellow and orange), and an unfocused window next to a focused one.
- A man page, `less`, htop, and real test-runner output. The badges were printed by a script using the same colour codes.
- Real language-server diagnostics and hover: the diagnostics were injected, and a diagnostic float I opened had closed before the capture.
- A linewise diff with added and deleted blocks, a clean-tree prompt, and a detached or rebasing git state.
- Real colour-blind viewing: simulation only.

## Captures
Each has a full-size `.png` and a 1600px `-s.png`, except the comparison sheets.
- `prompt`: git status, plain diff, failed command, subdirectory
- `a2`: git log, diff, `ls`, badges, faint text
- `copy`: tmux copy mode with a selection
- `copy2`: copy mode with search matches, SYNC, prefix held
- `bell`: eight windows, one with activity and one with a bell
- `cmd`, `menu`, `tree`, `popup`: tmux command prompt, menu, choose-tree (host name painted out), popup
- `narrow`: nine windows with COPY and ZOOM (the window is 160 columns, despite the name)
- `names`: automatic window names, `[tmux]`, half-blue border
- `ind-both`: `pane-border-indicators both` (rejected)
- `nv-visual`, `nv-search`, `nv-searching`, `nv-cmd`: visual line selection, after a search, during a search, command mode
- `nv-diag`, `nv-diagorder`: overlapping diagnostics in each order
- `nv-term`: three splits; `nv-narrow`: two splits with all four severities (also 160 columns)
- `nv-md`, `nv-picker-now`, `nv-blink`: Markdown, picker with a long path, completion
- `badge-mc25`, `nv-mc25`, `menu-mc25`: `minimum-contrast = 2.5`
- `prop-tmux`, `prop-picker`, `prop-diag`, `prop-bar1`, `prop-bar2`, `prop-tabline`, `prop-prompt`, `prop-blink`: proposed changes
- `cmp-contrast.png`, `cmp-bars.png`, `cmp-blink.png`, `zoom-details.png`: comparison sheets and crops
