-- this file contains the global options for the editor

local opt = vim.opt

------------------------------------------
-- file browser
------------------------------------------
-- display files in a tree style listing
vim.g.netrw_liststyle = 3

------------------------------------------
-- line numbers
------------------------------------------
-- set relative line number
opt.relativenumber = true
-- show current line number
opt.number = true

-- highlight current line
opt.cursorline = true

------------------------------------------
-- sane defaults for indentation
------------------------------------------
-- 4 spaces for tabs
opt.tabstop = 4
-- 4 spaces for indent width
opt.shiftwidth = 4
-- expand tab to spaces
opt.expandtab = true
-- copy indent from current line when starting a new line
opt.autoindent = true
opt.smartindent = true

-- allow backspace on indent, end of line or insert mode start position
opt.backspace = "indent,eol,start"

------------------------------------------
-- line wrapping
------------------------------------------
-- wrap long lines
opt.wrap = true
-- indent wrapped lines
opt.breakindent = true
-- avoid breaking words in the middle
opt.linebreak = true
-- mark where a line continues
opt.showbreak = "↪ "

------------------------------------------
-- search settings
------------------------------------------
-- search case insensitive...
opt.ignorecase = true
-- ... but not it begins with upper case
opt.smartcase = true

-- keep all matches highlighted, <leader>nh clears them
opt.hlsearch = true
-- shows the match while typing
opt.incsearch = true

------------------------------------------
-- colors
------------------------------------------
-- use true color for better color scheme
opt.termguicolors = true
-- the paper colorscheme is light only
opt.background = "light"

------------------------------------------
-- split windows
------------------------------------------
-- split vertical window to the right
opt.splitbelow = true
-- split horizontal window to the bottom
opt.splitright = true

------------------------------------------
-- sign column
------------------------------------------
-- always show the signcolumn, otherwise it would shift the
-- text each time diagnostics appear/become resolved. Two signs wide, so that a
-- diagnostic does not hide the git mark of its line
opt.signcolumn = "yes:2"

------------------------------------------
-- system clipboard
------------------------------------------
-- use system clipboard as the default register
opt.clipboard:append("unnamedplus")

------------------------------------------
-- mouse settings
------------------------------------------
opt.mouse = "a"
opt.mousefocus = true

------------------------------------------
-- beeps and bells
------------------------------------------
-- no beeps!
opt.errorbells = false
-- no bells!
opt.visualbell = false

------------------------------------------
-- backups
------------------------------------------
-- don't use swapfile
opt.swapfile = false
-- don't create annoying backup files
opt.backup = false

------------------------------------------
-- timings and responsiveness
------------------------------------------
opt.updatetime = 1000
opt.timeout = true
opt.timeoutlen = 500
opt.ttimeoutlen = 10

------------------------------------------
-- buffers and files
------------------------------------------
-- reload file if the file changes on the disk
opt.autoread = true
-- automatically save before :next, :make etc. Or when switching buffers
opt.autowrite = true
-- automatically write before running commands and changing files

-- change cwd to directory of buffer
opt.autochdir = true

------------------------------------------
-- miscellaneous
------------------------------------------
-- show me what I'm typing
-- reduce errors by providing immediate feedback
opt.showcmd = true
-- the statusline shows the mode
opt.showmode = false

-- one status line for the whole screen, instead of one per split
opt.laststatus = 3

-- draw every floating window with a single line border
opt.winborder = "single"

-- hide the ~ after the last line, hatch the filler lines in a diff
opt.fillchars = { eob = " ", diff = "╱" }

-- compact pop up menu
opt.pumheight = 10

-- ensure some lines remain are visible above and below when scrolling
-- keeps context visible around current line
opt.scrolloff = 10
