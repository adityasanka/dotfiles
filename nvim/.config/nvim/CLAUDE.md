# CLAUDE.md

This file provides guidance to Claude Code when working with this Neovim configuration.

## Directory Structure

```
.config/nvim/
├── init.lua                    # Entry point
├── lazy-lock.json              # Plugin version lock
├── colors/paper.lua            # Paper colourscheme (light only), loads lua/paper/
└── lua/
    ├── core/
    │   ├── init.lua            # Loads the modules below
    │   ├── file_path.lua       # Path of a buffer as the statusline shows it, shortened to fit
    │   ├── keymaps.lua         # Global keybindings (leader = Space)
    │   ├── options.lua         # Editor settings (4-space indent, relative lines, system clipboard)
    │   ├── tabline.lua         # Tab labels: number and file name
    │   └── windows.lua         # File name above each split, cursor line in the focused one only, red deletions in a gitsigns diff
    ├── paper/                  # Colourscheme: palette.lua (all hex values), groups.lua, plugins.lua
    ├── lualine/themes/paper.lua # Statusline theme
    └── plugins/
        ├── plenary.lua         # Shared dependency
        ├── ui/                 # Statusline, start screen, which-key, zen-mode
        ├── navigation/         # Telescope, oil.nvim, vim-tmux-navigator
        └── ide/                # LSP, completion, formatting, linting, treesitter, git
```

## Plugin Pattern

Each plugin returns a lazy.nvim spec:

```lua
return {
  "author/plugin-name",
  dependencies = { ... },
  config = function()
    -- setup
  end,
}
```

Plugins auto-load from `plugins/`, `plugins/ui/`, `plugins/navigation/`, and `plugins/ide/`.

## Language Support

Primary: **Go** (gopls, golangci-lint, gofumpt/goimports). Also: Lua, TypeScript, Python, Bash, Markdown.

## Key Integrations

- **Telescope**: Project root detection via .git, go.mod, Makefile
- **auto-session**: Session restore (suppressed in ~/, ~/Developer, ~/Downloads, ~/Desktop)
- **Zen mode**: Coordinates with tmux to hide status bar

## Colours

Paper is defined in `lua/paper/palette.lua`, a copy of `paper/palette.json` at the repo root. Change both together, then run `paper/verify_nvim.sh` from the repo root: it checks the palette, the highlight groups and the statusline in a headless Neovim, without touching the live config.

## Keymaps

| Key          | Action                |
| ------------ | --------------------- |
| `<leader>ff` | Find files            |
| `<leader>fG` | Find text in project  |
| `<leader>.`  | Go to definition      |
| `<leader>ca` | Code actions          |
| `<leader>mp` | Format file           |
| `<leader>a`  | Toggle symbol outline |
| `gc`         | Comment toggle        |
| `-`          | Open file explorer    |
| `ga`         | Align text (visual)   |
