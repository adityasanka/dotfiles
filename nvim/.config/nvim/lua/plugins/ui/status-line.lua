return {
	"nvim-lualine/lualine.nvim",
	dependencies = {
		"nvim-tree/nvim-web-devicons",
	},
	config = function()
		local lazy_status = require("lazy.status")
		local colors = require("paper").colors()
		local file_path = require("core.file_path")

		local function escape(text)
			return (vim.fn.strtrans(text):gsub("%%", "%%%%"))
		end

		-- quiet directory, bold file name, and a mark if modified or read-only
		local function file()
			local buf = vim.api.nvim_get_current_buf()
			local path = file_path.of(buf)
			if path == "" then
				return ""
			end
			-- a directory listing: its last part is the name
			local slash = path:match("[^/]/$") and "/" or ""
			path = slash == "" and path or path:sub(1, -2)

			local budget = math.max(24, math.floor(vim.o.columns * 0.4))
			local directory, name = file_path.shorten(path, budget)
			-- cut the name only where it cannot fit next to the mode and position
			name = file_path.truncate(name, math.max(8, vim.o.columns - 31))

			local bo, mark = vim.bo[buf], ""
			if bo.modified and (bo.buftype == "" or bo.buftype == "acwrite") then
				mark = " %#StatusLineModified#[+]"
			elseif bo.buftype == "" and bo.readonly then
				mark = " %#StatusLineDirectory#[RO]"
			elseif bo.buftype == "" and not bo.modifiable then
				mark = " %#StatusLineDirectory#[-]"
			end
			return ("%%#StatusLineDirectory#%s%%#StatusLineFile#%s%s"):format(
				escape(directory),
				escape(name .. slash),
				mark
			)
		end

		-- padded, so that the path stays where it is when the mode changes
		local function mode(name)
			return ("%-7s"):format(({ ["O-PENDING"] = "NORMAL", TERMINAL = "TERM" })[name] or name)
		end

		-- a panel, a picker or a terminal has no position worth showing
		local function has_position()
			return vim.bo.buftype == "" or vim.bo.buftype == "help"
		end

		require("lualine").setup({
			options = {
				-- one flat strip: no separators and no blocks
				component_separators = "",
				section_separators = "",
				theme = "paper",
				icons_enabled = true,
			},
			sections = {
				lualine_a = { { "mode", fmt = mode } },
				lualine_b = {},
				lualine_c = {
					file,
					{
						"diagnostics",
						sources = { "nvim_diagnostic" },
						sections = { "error", "warn", "info", "hint" },
						diagnostics_color = {
							error = { fg = colors.red, bg = colors.tint, gui = "bold" },
							warn = { fg = colors.ochre, bg = colors.tint, gui = "bold" },
							info = { fg = colors.blue, bg = colors.tint, gui = "bold" },
							hint = { fg = colors.teal, bg = colors.tint, gui = "bold" },
						},
						symbols = { error = "E", warn = "W", info = "I", hint = "H" },
						colored = true,
						update_in_insert = true,
						always_visible = false,
					},
				},
				lualine_x = {
					{
						lazy_status.updates,
						cond = lazy_status.has_updates,
					},
				},
				lualine_y = {
					{
						"branch",
						-- same branch glyph as the starship prompt
						icon = "",
						-- in a narrow window the file name needs the room
						cond = function()
							return vim.o.columns >= 100
						end,
						fmt = function(name)
							return file_path.truncate(name, math.max(10, math.floor(vim.o.columns * 0.2)))
						end,
					},
				},
				lualine_z = {
					-- wide enough for 12345:120, so that the branch stays put
					{ "%9(%l:%c%)", cond = has_position },
					{ "progress", cond = has_position },
				},
			},
		})
	end,
}
