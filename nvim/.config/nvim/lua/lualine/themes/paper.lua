-- Lualine theme for the Paper colourscheme: one flat strip. The mode is bold
-- text in its own colour and the rest is quiet.

local c = require("paper").colors()

local quiet = { fg = c.grey, bg = c.tint }

local function mode(color)
	return {
		a = { fg = color, bg = c.tint, gui = "bold" },
		b = quiet,
		c = quiet,
		x = quiet,
		y = quiet,
		z = quiet,
	}
end

return {
	normal = mode(c.blue),
	insert = mode(c.green),
	visual = mode(c.purple),
	replace = mode(c.red),
	command = mode(c.ochre),
	terminal = mode(c.green),
	inactive = { a = quiet, b = quiet, c = quiet, x = quiet, y = quiet, z = quiet },
}
