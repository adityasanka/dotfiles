-- Paper: a light-only colourscheme. Load it with `:colorscheme paper`.

local palette = require("paper.palette")

local M = {}

--- Colours by role: paper, selection, cursorline, the named ANSI colours
--- (ink, red, green, ...) and the surfaces (diff_add, search, ghost, ...).
function M.colors()
	local c = {
		paper = palette.background,
		selection = palette.selection,
		cursorline = palette.cursorline,
	}
	for name, index in pairs(palette.names) do
		c[name] = palette.ansi[index + 1]
	end
	return vim.tbl_extend("error", c, palette.surfaces)
end

function M.load()
	-- clearing first also unsets g:colors_name, so setting 'background' below
	-- does not load the colourscheme a second time
	vim.cmd("highlight clear")
	if vim.g.syntax_on then
		vim.cmd("syntax reset")
	end
	vim.o.background = "light"
	vim.g.colors_name = "paper"

	local colors = M.colors()
	for _, module in ipairs({ "paper.groups", "paper.plugins" }) do
		for group, spec in pairs(require(module).get(colors)) do
			vim.api.nvim_set_hl(0, group, spec)
		end
	end

	for i, color in ipairs(palette.ansi) do
		vim.g["terminal_color_" .. (i - 1)] = color
	end
end

return M
