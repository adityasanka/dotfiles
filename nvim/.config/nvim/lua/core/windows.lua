-- What tells split windows apart: a file name above each one, and a cursor line
-- in the focused window only.

local M = {}

-- the file name, right-aligned; WinBar and WinBarNC colour it by focus
local LABEL = "%=%t "

local function is_float(win)
	return vim.api.nvim_win_get_config(win).relative ~= ""
end

--- An ordinary window: a split that shows a file, not a plugin's panel.
local function is_file(win)
	return not is_float(win) and vim.bo[vim.api.nvim_win_get_buf(win)].buftype == ""
end

--- Sets a window option without changing the default for new windows.
local function set(win, option, value)
	if vim.wo[win][option] ~= value then
		-- a window one line high has no room for a label
		pcall(vim.api.nvim_set_option_value, option, value, { win = win, scope = "local" })
	end
end

local function update_labels(wins)
	local files = vim.tbl_filter(is_file, wins)
	-- The two sides of a diff must start on the same row, so if one side is a
	-- plugin's buffer (an older revision, say) neither gets a label.
	local label_diffs = vim.iter(wins):all(function(win)
		return not vim.wo[win].diff or is_file(win)
	end)
	for _, win in ipairs(wins) do
		local current = vim.wo[win].winbar
		if #files > 1 and is_file(win) and (label_diffs or not vim.wo[win].diff) then
			-- leave a window bar that something else has set
			if current == "" then
				set(win, "winbar", LABEL)
			end
		elseif current == LABEL then
			set(win, "winbar", "")
		end
	end
end

-- An unfocused window gets 'cursorlineopt' "number" instead of 'nocursorline'.
-- Window options are copied to new windows and saved in sessions, and this value
-- can still be told from a cursor line that was switched off on purpose.
local function update_cursorlines(wins)
	local focused = vim.api.nvim_get_current_win()
	for _, win in ipairs(wins) do
		if win == focused then
			if vim.wo[win].cursorlineopt == "number" then
				set(win, "cursorlineopt", "both")
			end
		elseif not is_float(win) then
			set(win, "cursorlineopt", "number")
		end
	end
end

function M.update()
	local wins = vim.api.nvim_tabpage_list_wins(0)
	update_labels(wins)
	update_cursorlines(wins)
end

local pending = false

--- Updates once, after the current command is done with the windows.
local function schedule_update()
	if not pending then
		pending = true
		vim.schedule(function()
			pending = false
			M.update()
		end)
	end
end

local group = vim.api.nvim_create_augroup("CoreWindows", { clear = true })

vim.api.nvim_create_autocmd({
	"VimEnter",
	"SessionLoadPost",
	"WinEnter",
	"WinLeave",
	"WinNew",
	"WinClosed",
	"TabEnter",
	"BufWinEnter",
	"TermOpen",
}, { group = group, callback = schedule_update })

vim.api.nvim_create_autocmd("OptionSet", {
	group = group,
	pattern = { "diff", "buftype" },
	callback = schedule_update,
})

-- A float that shows the same buffer (zen-mode does) starts with the options of
-- the window it opens from, label included. Take it off before it is drawn.
vim.api.nvim_create_autocmd("WinNew", {
	group = group,
	callback = function()
		local win = vim.api.nvim_get_current_win()
		if vim.wo[win].winbar == LABEL and is_float(win) then
			set(win, "winbar", "")
		end
	end,
})

return M
