-- What tells split windows apart: a file name above each one, and a cursor line
-- in the focused window only. In a gitsigns diff, also red for deleted lines.

local M = {}

-- the file name, right-aligned; WinBar and WinBarNC colour it by focus
local LABEL = "%=%{v:lua.require'core.windows'.label()} "

-- the code of a deleted line, red as in Diffview
local DELETED = "DiffAdd:GitSignsDeletePreview"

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

--- The name of a file at an earlier revision, nil for any other buffer.
local function revision_name(name)
	local path = name:match("^diffview://(.*)$") or name:match("^fugitive://(.*)$")
	if name:find("^diffview:///panels/") or name == "diffview://null" then
		return nil
	end
	-- gitsigns://<git directory>//<revision>:<path>; the index is revision ":0"
	path = path or name:match("^gitsigns://.-//:?[^:]*:(.*)$")
	local tail = path and vim.fs.basename(path)
	return tail ~= "" and tail or nil
end

--- The label of the current window: the name of its file, with as many
--- directories as it takes to tell it from another file of that name in the tab,
--- or with "(old)" for an earlier revision.
function M.label()
	local path = vim.api.nvim_buf_get_name(0)
	local old = revision_name(path)
	if old then
		return vim.fn.strtrans(old) .. " (old)"
	elseif not is_file(0) or path == "" or path:find("^%a[%w+.-]*://") then
		-- as in the tab line: an Oil directory ends in a slash
		return vim.fn.strtrans(path:match("[^/]+/?$") or "[No Name]")
	end

	local others = {}
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local other = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
		if is_file(win) and other ~= path and not revision_name(other) then
			others[#others + 1] = other
		end
	end
	local directory, label = vim.fs.dirname(path), vim.fs.basename(path)
	while directory ~= "/" and vim.iter(others):any(function(other)
		return vim.endswith(other, "/" .. label)
	end) do
		directory, label = vim.fs.dirname(directory), vim.fs.basename(directory) .. "/" .. label
	end
	return vim.fn.strtrans(label)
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

--- In a diff against an earlier revision, a line that only the old file has was
--- deleted. To Neovim it is an added line of that window, so it would be green.
local function update_diffs(wins)
	for _, win in ipairs(wins) do
		local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(win))
		local old = vim.wo[win].diff and vim.startswith(name, "gitsigns://")
		local current = vim.wo[win].winhighlight
		local mappings = vim.split(current, ",", { trimempty = true })
		local mapped = vim.list_contains(mappings, DELETED)
		if old and not mapped and not current:find("DiffAdd:", 1, true) then
			mappings[#mappings + 1] = DELETED
			set(win, "winhighlight", table.concat(mappings, ","))
		elseif mapped and not old then
			-- copied to a new window, or the diff is over
			mappings = vim.tbl_filter(function(mapping)
				return mapping ~= DELETED
			end, mappings)
			set(win, "winhighlight", table.concat(mappings, ","))
		end
	end
end

function M.update()
	local wins = vim.api.nvim_tabpage_list_wins(0)
	update_labels(wins)
	update_diffs(wins)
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
