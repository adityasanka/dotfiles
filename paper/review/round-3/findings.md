# Paper, round 3: independent review findings

Reviewed state: `paper-theme` at 7f88a4f. Ghostty 1.4.0, tmux 3.8a. Captures are in `cap/` (full size, and `-s.png` at 1600px). "Paper" is #F6F6F3. Every proposal below was applied to a copy, never to the repo. `paper/verify.sh` was NOT run on the copies; some checks pin the old values and will need updating. Full patches: `nvim-proposed.diff`, `tmux-proposed.diff`, `starship-proposed.diff`, `palette-256-lines.txt`.

## 1. Faint text is still hard to read (HIGH)
- Where: Ghostty, so every CLI that dims hints, timings, paths and key hints.
- Evidence: `cap/ghostty-colours.png` (faint column), `cap/cli.png`. Measured from solid faint cells: default text 3.9:1, faint colours 2, 3, 4, 5, 6 and 8 about 3.0:1, faint 1 3.5:1, faint 7 2.7:1.
- Cause: `alpha-blending = linear-corrected` blends in linear light. `faint-opacity = 0.8` would give 7.9:1 for default text with ordinary blending; here it gives 3.9:1. The round 2 change therefore fell well short.
- Why: research criteria 1 and 3 (body text at least 4.5:1; quiet text must still be readable).
- Change: `ghostty/.config/ghostty/config`: `faint-opacity = 0.93`.
- TESTED. After: default 7.7:1, colours 4.4 to 4.6:1, faint 1 5.8:1, faint 7 3.7:1. `cap/ghostty-colours-after.png`, `cap/cli-after.png`. Cost: faint coloured text is now only slightly paler than plain coloured text.

## 2. 256-colour text is either too pale or flat black (HIGH)
- Where: any CLI using 256-colour codes (inline code, paths, keys, muted greys).
- Evidence: `cap/ghostty-colours.png`, bottom rows. The theme defines only colours 0 to 15. Of colours 16 to 255 as text on paper, 64 sit between 2.5 and 4.5:1 and stay weak (246 is 2.8, 244 is 3.65, 203 is 2.75). Another 123 are under 2.5:1, so `minimum-contrast` turns them pure black: a "muted" grey 250 comes out stronger than body text.
- Weak indices: 28-37, 63-70, 98-105, 130-141, 163-174, 196-205, 243-246.
- Change: append the 72 lines in `palette-256-lines.txt` to `themes/Paper` (e.g. `palette = 246=...`). Each keeps its hue and is darkened to at least 4.6:1. The paler ones are left alone because programs use them as backgrounds.
- TESTED: `cap/ghostty-colours-after.png`, `cap/cli-after.png`. The very pale indices still turn black. `palette-generate = true` was also tried: it leaves many pale entries and mutes the hues, so it is worse.

## 3. Truecolour inline code stays below 4.5:1 (HIGH for the owner's Claude CLI complaint)
- Where: programs that send their own RGB values. The palette cannot affect these.
- Evidence: last text row of `cap/cli.png`. rgb(87,105,247), a lavender blue used here as a sample, is 4.07:1; rgb(153,153,153) is 2.63:1; rgb(215,119,87) is 2.91:1. I did not run `claude`, so which values it sends is NOT confirmed.
- Change: in the program, choose a theme that uses ANSI colours (all of ANSI 1-14 are 4.6 to 8.7:1 on paper). Together with finding 1 this covers coloured and dim text.
- NOT TESTED in the program itself. The terminal-side alternative, `minimum-contrast = 4.5`, was tested in `cap/ghostty-colours-min45.png`: it fixes these but turns them black, turns Neovim's ghost grey (3.12:1) black, and turns some text on the selection tint black. I do not recommend it.

## 4. The tmux bar loses the session, clock and mode words when it runs out of room (HIGH)
- Where: narrow windows, or several long window names.
- Evidence: `cap/tm-bars-before-after.png`, `cap/tm-bar100*.png`, `cap/tm-bar80*.png`. Four windows, one with a 32-character directory name. At 100 columns the time disappears, and `^A` and `COPY` never show. At 80 columns the session goes too.
- Cause: `absolute-centre` draws the window list over the left and right parts, and directory names have no length limit.
- Why: criteria 12 and 15 (mode always visible; bars degrade gracefully). The mode words vanish without a sign.
- Change, `tmux.conf` (layout at full width is unchanged): shorten names to 20 characters, or 10 below 120 columns, with `#{=/#{?#{e|<:#{client_width},120},10,20}/…:window_name}` in both window formats; drop the date below 120 columns; and on `client-resized` / `client-attached` switch `status-justify` to `centre` below 120 columns. Exact lines in `tmux-proposed.diff`.
- TESTED: lower half of `cap/tm-bars-before-after.png`. Everything is visible at 100 and 80 columns. In narrow windows the list shifts 2 to 3 cells when a mode word appears.

## 5. The editor shows that a line is wrong, but not why (MEDIUM)
- Where: Neovim diagnostics.
- Evidence: `cap/nv-f-diag.png`. The error line has only an `E` and a wavy underline. The message needs `<leader>xd` or Trouble.
- Change: `linting.lua`, in `vim.diagnostic.config`: `virtual_text = { current_line = true, spacing = 2, prefix = "" }`. Only the cursor line shows its message, so the page stays quiet.
- TESTED: `cap/nv-after-f-diag.png`. It appears after a short pause; long messages are cut at the window edge.

## 6. A diagnostic hides the git mark on the same line (MEDIUM)
- Evidence: `cap/nv-f-diag.png`, line 9 is changed and has a warning: only `W` shows.
- Change: `options.lua`: `opt.signcolumn = "yes:2"`.
- TESTED: `cap/nv-after-f-diag.png` shows `W` and the blue bar. Cost: two columns of width, and a line with two diagnostics shows both letters.

## 7. The same deletion is green in one diff view and red in the other (MEDIUM)
- Where: `<leader>gd` (gitsigns) against `<leader>td` (Diffview).
- Evidence: `cap/nv-f-diff.png` against `cap/nv-f-diffview.png`. `report(links, true)` was deleted: green on the left in the first, red in the second. The filler is a loud dark hatch on pink in the first, pale in the second.
- Why: criterion 18 (one hue, one meaning).
- Change: `groups.lua`: `DiffDelete = { fg = c.pale }`; in `core/windows.lua`, set `winhighlight = "DiffAdd:GitSignsDeletePreview"` on diff windows whose buffer name starts with `gitsigns://`.
- TESTED: `cap/nv-after-f-diff.png`.

## 8. The selected row in the picker and completion menu loses its detail (MEDIUM)
- Evidence: `cap/nv-f-picker.png`. On the selected row the matched letters are no longer blue and the folder is as bold and dark as the file name; other rows show both. Same loss of matched letters in `cap/nv-f-complete.png`.
- Also: the file icon touches the name (`TSsample.ts`), left over from round 2 item 14.
- Change: `plugins.lua`: `TelescopeSelection` and `BlinkCmpMenuSelection` = `{ bg = c.selection, bold = true }` (no `fg`). For the icon, wrap `telescope.utils.transform_devicons` to add a second space (`nvim-proposed.diff`).
- TESTED: `cap/nv-after-f-picker.png`, `cap/nv-after-f-complete.png`.

## 9. Split labels do not tell two files of the same name apart (MEDIUM)
- Evidence: `cap/nv-f-labels.png` (two different files, both `sample.go`); `cap/nv-f-diffview.png` (old and new both `sample.go`).
- Change: `core/windows.lua`: replace `%t` with a function that adds the parent directory when names clash, and `(old)` for an earlier revision.
- TESTED: `cap/nv-after-f-labels.png`, `cap/nv-after-f-diffview.png`.

## 10. Deep in a repository the prompt drops the repository name (MEDIUM)
- Evidence: `cap/prompt.png`: `co/src/internal/handlers/v2/users` shows as `handlers/v2/users`, with no sign that something was cut.
- Change: `starship.toml`, `[directory]`: `truncation_length = 8`. At the repository root nothing changes.
- TESTED: `cap/prompt-after.png`. Outside a repository, up to eight directories will show.

## 11. A merge conflict looks like any other change in the prompt (MEDIUM)
- Evidence: `cap/prompt.png`: a conflict is a lone ochre `=`; a diverged branch is a tiny `⇕` with no count. A 76-character branch name is printed whole.
- Change: `starship.toml`, `[git_status]`: `conflicted = "[conflict ](bright-red)"`, `ahead = "⇡$count"`, `behind = "⇣$count"`, `diverged = "⇡$ahead_count⇣$behind_count"`; `[git_branch]`: `truncation_length = 40`.
- TESTED: `cap/prompt-after.png` (which also adds a second space after the branch icon).

## 12. In the tmux tree the active pane is red and the others are blue (LOW)
- Evidence: `cap/tm-tree-preview.png`. tmux's default `tree-mode-preview-style` was not overridden. Everywhere else blue is active and red is an error.
- Change: `tmux.conf`: `setw -g tree-mode-preview-style "fg=#{?#{||:#{&&:#{pane_format},#{pane_active}},#{&&:#{window_format},#{window_active}}},#{@paper_blue},#{@paper_grey}},bold"`.
- TESTED: `cap/tm-after-tree-preview.png`.

## 13. An unused variable is the palest text on the screen, even when it is an error (LOW)
- Evidence: `cap/nv-f-unused.png`: `links` has an error but is drawn in ghost grey, 3.12:1 on paper and 2.85:1 on the cursor line.
- Change: `groups.lua`: `DiagnosticUnnecessary = { fg = c.grey }` (6.2:1).
- TESTED: `cap/nv-after-f-unused.png`.

## 14. Links in help pages look switched off (LOW)
- Evidence: `cap/nv-f-help.png`: `usr_07.txt` and `gO` are grey, quieter than the text around them; links in Markdown are blue.
- Change: `groups.lua`: `["@markup.link.vimdoc"] = { fg = c.blue, underline = true }`.
- TESTED: `cap/nv-after-f-help.png`.

## Seen but not a finding
- A tmux bell turns the window name into a dark grey block (`cap/tm-bell.png`), against the "no filled blocks" rule. The owner declined the round 2 proposal on this, so it is not proposed again.
- tmux clock mode (prefix t) shows `#` marks inside the digits, because `minimum-contrast` lifts text that tmux hides (`cap/tm-clock.png`). It is also 24-hour while the bar is 12-hour.
- Black text on ANSI 7 is 3.2:1: readable, just above the lift threshold.
- Ochre on the selection and accents on the search tint are 4.42 to 4.49:1, a hair under 4.5.
- Italic is switched off in Ghostty, so `*italic*` in Markdown has no visual difference except its asterisks.
- Lazy's plugin list uses red for ordinary dependencies (`cap/nv-lazy.png`). Rarely opened.

## Not tested
- Mouse selection in Ghostty (only the selection colour as a cell background, and Neovim and tmux selections).
- `bat` and `delta` (not installed); live grep (no `rg` binary on PATH here, so the picker printed an error).
- Real language servers: diagnostics and the hover window were injected; signature help was not shown.
- A right-click on the tmux bar (the menu was opened with `display-menu`), and the Neovim terminal buffer (looked at, capture deleted because it showed the host name).
