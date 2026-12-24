-- Lualine theme for the Paper colourscheme: a solid ink bar. The mode (a) and
-- the position (y) are blocks in the colour of the current mode.

local c = require("paper").colors()

local function mode(color)
	local block = { fg = c.paper, bg = color, gui = "bold" }
	return {
		a = block,
		b = { fg = c.paper, bg = c.ink },
		c = { fg = c.pale, bg = c.ink },
		x = { fg = c.pale, bg = c.ink },
		y = block,
		z = { fg = c.pale, bg = c.ink },
	}
end

local quiet = { fg = c.pale, bg = c.ink }

return {
	normal = mode(c.blue),
	insert = mode(c.green),
	visual = mode(c.purple),
	replace = mode(c.red),
	command = mode(c.ochre),
	terminal = mode(c.green),
	inactive = { a = quiet, b = quiet, c = quiet, x = quiet, y = quiet, z = quiet },
}
