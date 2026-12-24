return {
	"nvim-lualine/lualine.nvim",
	dependencies = {
		"nvim-tree/nvim-web-devicons",
	},
	config = function()
		local lazy_status = require("lazy.status")
		local colors = require("paper").colors()

		require("lualine").setup({
			options = {
				-- Disable sections and component separators
				component_separators = "",
				section_separators = "",
				theme = "paper",
				icons_enabled = true,
			},
			sections = {
				lualine_a = {
					-- two ink cells (the sign column's width), so the mode block
					-- starts where the line numbers do
					{
						function()
							return "  "
						end,
						padding = 0,
						color = { fg = colors.ink, bg = colors.ink },
					},
					"mode",
				},
				lualine_b = {
					-- same branch glyph as the starship prompt
					{ "branch", icon = "" },
				},
				lualine_c = {
					{
						"diagnostics",
						sources = { "nvim_diagnostic" },
						sections = { "error", "warn", "info", "hint" },
						diagnostics_color = {
							error = { fg = colors.paper, bg = colors.red, gui = "bold" },
							warn = { fg = colors.paper, bg = colors.ochre, gui = "bold" },
							info = { fg = colors.paper, bg = colors.blue, gui = "bold" },
							hint = { fg = colors.paper, bg = colors.teal, gui = "bold" },
						},
						symbols = { error = "E ", warn = "W ", info = "I ", hint = "H " },
						colored = true,
						update_in_insert = true,
						always_visible = false,
						-- each severity is a block: put the left padding inside the first one
						padding = { left = 0, right = 1 },
						fmt = function(status)
							return (status:gsub("^%%#.-#", "%0 "))
						end,
					},
				},
				lualine_x = {
					{
						lazy_status.updates,
						cond = lazy_status.has_updates,
					},
				},
				lualine_y = {
					{ "progress", icon = "", color = { fg = colors.paper, bg = colors.ink, gui = "none" } },
					{ "location", icon = "" },
				},
				lualine_z = {
					{ "filename", path = 1 },
				},
			},
		})
	end,
}
