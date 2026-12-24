# CLAUDE.md

This file provides guidance to Claude Code when working with this repository.

## Overview

This is a personal dotfiles monorepo using GNU Stow for symlink management. Each tool is a separate stow package that can be independently installed.

**Tools managed:** nvim, tmux, ghostty, git, starship, htop, claude

## Stow Structure

Each package follows the pattern where files mirror their target location relative to `$HOME`:

```
tool/.config/tool/config  →  ~/.config/tool/config
git/.gitmessage           →  ~/.gitmessage
```

**Usage:**

- Install: `stow -t ~ <package>`
- Remove: `stow -D -t ~ <package>`
- Restow (update symlinks): `stow -R -t ~ <package>`

Always backup existing configs before stowing.

## Commit Convention

Commits follow the format: `[Tool-Name] Description`

Examples:

- `[Vim] Fix LSP config error for non-server tools`
- `[Ghostty] Add keybind and ignore backup files`
- `[Claude] Add git-commit skill for Claude Code`

## Tool Integration

These tools are configured to work together:

- **tmux + nvim**: vim-tmux-navigator enables seamless pane/split navigation
- **ghostty + tmux**: Keybinds coordinated (Alt+Left/Right passed to tmux)
- **Theme**: Paper, a light theme shared by ghostty, nvim and tmux. See below.

## Paper Theme

Paper is the light theme the terminal tools share: ink (`#222222`) on paper (`#F6F6F3`) with six accents, set in Berkeley Mono.

- **Palette**: `paper/palette.json` is the single source. Ghostty (`themes/Paper`), Neovim (`lua/paper/palette.lua`) and tmux (the `@paper_*` options at the top of `tmux.conf`) each hold a copy, because a stowed config cannot read a file outside its package. The verify commands fail if a copy drifts from the source, so change a colour in `palette.json` first, then in the copies.
- **Verify**: `paper/verify.sh` runs every check (palette, ghostty, nvim, prompt, tmux); `paper/verify.sh nvim` runs one. Each prints one line per failed expectation and exits non-zero. None reads or writes the live config in the home directory.
- **After a theme change**: run the verify command for the tool, fix what it reports, and repeat until it passes. For what a script cannot judge, take a picture with `paper/shot.sh` and compare it with the canvas images in `paper/reference/`.
- `paper/` is not a stow package. Details are in `paper/README.md`.
