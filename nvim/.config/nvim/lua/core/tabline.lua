-- The tab line: the number and the file name of each tab, " 1 init.lua ".

local M = {}

local function label(tab)
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
		if vim.bo[vim.api.nvim_win_get_buf(win)].filetype:find("^Diffview") then
			return "Diff"
		end
	end
	local buf = vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab))
	-- an Oil directory ends in a slash
	local name = vim.api.nvim_buf_get_name(buf):match("[^/]+/?$")
	return name or "[No Name]"
end

function M.render()
	local current = vim.api.nvim_get_current_tabpage()
	local parts = {}
	for i, tab in ipairs(vim.api.nvim_list_tabpages()) do
		local text = vim.fn.strtrans(label(tab)):gsub("%%", "%%%%")
		-- %1T makes it clickable
		parts[i] = ("%%%dT%%#%s# %d %s "):format(i, tab == current and "TabLineSel" or "TabLine", i, text)
	end
	return table.concat(parts, "%#TabLineFill# ") .. "%#TabLineFill#%T"
end

vim.o.tabline = "%!v:lua.require'core.tabline'.render()"

return M
