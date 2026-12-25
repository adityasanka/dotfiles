-- The path of a buffer as the statusline shows it: relative to its git
-- repository, and shortened to fit.

local M = {}

local width = vim.api.nvim_strwidth

--- Shortens `path` to `budget` cells. The file name is kept whole.
---   lua/plugins/ui/status-line.lua
---   l/p/ui/status-line.lua          leading directories to one character
---   …/ui/status-line.lua            then dropped
---   …/status-line.lua
---@return string directory "" or ending in a slash
---@return string name
function M.shorten(path, budget)
	local parts = vim.split(path, "/", { plain = true })
	local name = table.remove(parts)

	local function join(from)
		local directory = #parts >= from and table.concat(parts, "/", from) .. "/" or ""
		return (from > 1 and "…/" or "") .. directory
	end
	local function fits(directory)
		return width(directory) + width(name) <= budget
	end

	if fits(join(1)) then
		return join(1), name
	end
	for i = 1, #parts - 1 do
		-- .config becomes .c
		parts[i] = parts[i]:match("^%.") and vim.fn.strcharpart(parts[i], 0, 2) or vim.fn.strcharpart(parts[i], 0, 1)
	end
	for from = 1, #parts + 1 do
		if fits(join(from)) then
			return join(from), name
		end
	end
	return #parts > 0 and "…/" or "", name
end

--- Cuts text to `max` cells, ending in "…".
function M.truncate(text, max)
	if width(text) <= max then
		return text
	end
	local chars = vim.fn.strchars(text)
	while chars > 0 and width(vim.fn.strcharpart(text, 0, chars)) > max - 1 do
		chars = chars - 1
	end
	return vim.fn.strcharpart(text, 0, chars) .. "…"
end

-- buffer number -> { name, root }: looking for the root reads the disk
local roots = {}
vim.api.nvim_create_autocmd("BufWipeout", {
	group = vim.api.nvim_create_augroup("CoreFilePath", { clear = true }),
	callback = function(args)
		roots[args.buf] = nil
	end,
})

local function git_root(buf, name)
	local cached = roots[buf]
	if not cached or cached.name ~= name then
		cached = { name = name, root = vim.fs.root(buf, ".git") }
		roots[buf] = cached
	end
	return cached.root
end

--- The path to show for a buffer, "" for one that has none to show.
function M.of(buf)
	local name = vim.api.nvim_buf_get_name(buf)
	local buftype = vim.bo[buf].buftype
	local directory = name:match("^oil://(/.*)$")
	if directory then
		return vim.fn.fnamemodify(directory, ":~")
	elseif vim.bo[buf].filetype:find("^Diffview") then
		-- its panels: DiffviewFiles and DiffviewFileHistory
		return "Diff"
	elseif buftype == "terminal" then
		return "terminal"
	elseif buftype == "quickfix" then
		return "quickfix"
	elseif name == "" then
		return buftype == "" and "[No Name]" or ""
	elseif buftype ~= "" or name:match("^%a[%w+.-]*://") then
		return vim.fs.basename(name)
	end
	local root = git_root(buf, name)
	return root and vim.fs.relpath(root, name) or vim.fn.fnamemodify(name, ":.:~")
end

return M
