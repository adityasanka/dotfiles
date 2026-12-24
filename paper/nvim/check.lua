-- The checks behind verify_nvim.sh, which runs this file twice:
--   PAPER_CHECK=colourscheme  the colourscheme alone, under `nvim --clean`
--   PAPER_CHECK=config        the full config, with isolate.lua loaded
-- Every expected colour comes from paper/palette.json, never from the config.

local env = vim.env
local full = env.PAPER_CHECK == "config"
-- (an empty variable reads as nil) without plugins the clean run is the only one, so it takes the shared checks
local shared = full or not env.PAPER_PLUGINS
local out = assert(io.open(env.PAPER_OUT, "w"))

local function say(line)
	out:write((line:gsub("\n", " ")), "\n")
end

local function show(value)
	return type(value) == "string" and value or vim.inspect(value, { newline = " ", indent = "" })
end

local function expect(what, expected, actual)
	if not vim.deep_equal(expected, actual) then
		say(("FAIL %s: expected %s, actual %s"):format(what, show(expected), show(actual)))
	end
end

local function read(path)
	local file = assert(io.open(path))
	local text = file:read("*a")
	file:close()
	return text
end

local palette = vim.json.decode(read(env.PAPER_DIR .. "/palette.json"))
local c = { paper = palette.background, selection = palette.selection, cursorline = palette.cursorline }
for name, index in pairs(palette.names) do
	c[name] = palette.ansi[index + 1]
end
for name, color in pairs(palette.surfaces) do
	c[name] = color
end

local function hex(number)
	return number and ("#%06X"):format(number)
end

local ATTRIBUTES = { "bold", "italic", "underline", "undercurl", "strikethrough", "reverse" }

--- A highlight as text, "fg=#222222 bg=#F6F6F3 bold", to compare and to print.
local function style(hl)
	local parts = {}
	for _, key in ipairs({ "fg", "bg", "sp" }) do
		if hl[key] then
			parts[#parts + 1] = key .. "=" .. hl[key]
		end
	end
	for _, key in ipairs(ATTRIBUTES) do
		if hl[key] then
			parts[#parts + 1] = key
		end
	end
	return #parts > 0 and table.concat(parts, " ") or "nothing set"
end

local function group(name)
	local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
	hl.fg, hl.bg, hl.sp = hex(hl.fg), hex(hl.bg), hex(hl.sp)
	return hl
end

local function expect_group(name, hl)
	expect(name, style(hl), style(group(name)))
end

------------------------------------------
-- palette
------------------------------------------
local function check_palette_module()
	local module = dofile(env.PAPER_CONFIG .. "/lua/paper/palette.lua")
	local function compare(path, expected, actual)
		if type(expected) ~= "table" or type(actual) ~= "table" then
			return expect("palette.lua " .. path, expected, actual)
		end
		local keys = vim.tbl_extend("keep", {}, expected, actual)
		for key in vim.spairs(keys) do
			compare(path == "" and tostring(key) or path .. "." .. key, expected[key], actual[key])
		end
	end
	compare("", palette, module)
end

--- Any other colour is a Neovim default that the colourscheme forgot.
local function check_no_stray_colours()
	local known = {}
	for _, color in pairs(c) do
		known[color] = true
	end
	for _, color in ipairs(palette.ansi) do
		known[color] = true
	end
	for _, name in ipairs(vim.fn.getcompletion("", "highlight")) do
		-- Neovim's own debugging groups
		if not name:find("^RedrawDebug") and not name:find("^Nvim") then
			local hl = group(name)
			for _, key in ipairs({ "fg", "bg", "sp" }) do
				if hl[key] and not known[hl[key]] then
					say(("FAIL %s %s: expected a palette colour, actual %s"):format(name, key, hl[key]))
				end
			end
		end
	end
end

local function check_terminal_colours()
	for i, color in ipairs(palette.ansi) do
		local name = "terminal_color_" .. (i - 1)
		expect(name, color, vim.g[name])
	end
end

------------------------------------------
-- highlight groups
------------------------------------------
local function check_editor_groups()
	for name, hl in
		vim.spairs({
			Normal = { fg = c.ink, bg = c.paper },
			CursorLine = { bg = c.cursorline },
			CursorLineNr = { fg = c.ink, bold = true },
			LineNr = { fg = c.grey },
			WinSeparator = { fg = c.ink },
			NonText = { fg = c.pale },
			Whitespace = { fg = c.pale },
			EndOfBuffer = { fg = c.paper },
			Visual = { bg = c.selection },
			Search = { fg = c.ink, bg = c.search },
			CurSearch = { fg = c.paper, bg = c.ochre },
			IncSearch = { fg = c.paper, bg = c.ochre },
			MatchParen = { bold = true, underline = true },
			SignColumn = { fg = c.grey, bg = c.paper },
			ColorColumn = { bg = c.cursorline },
			Folded = { fg = c.grey, bg = c.cursorline },
			StatusLine = { fg = c.paper, bg = c.ink },
			Pmenu = { fg = c.ink, bg = c.paper },
			PmenuSel = { bg = c.selection },
			NormalFloat = { fg = c.ink, bg = c.paper },
			FloatBorder = { fg = c.ink, bg = c.paper },
			Title = { fg = c.ink, bold = true },
			Directory = { fg = c.blue },
			ErrorMsg = { fg = c.red },
			WarningMsg = { fg = c.ochre },
			MoreMsg = { fg = c.blue },
			Question = { fg = c.blue },
			SpellBad = { sp = c.red, undercurl = true },
			SpellCap = { sp = c.ochre, undercurl = true },
			SpellLocal = { sp = c.teal, undercurl = true },
			SpellRare = { sp = c.purple, undercurl = true },
			DiffAdd = { bg = c.diff_add },
			DiffChange = { bg = c.diff_change },
			DiffDelete = { fg = c.grey, bg = c.diff_delete },
			DiffText = { bg = c.diff_text },
		})
	do
		expect_group(name, hl)
	end
end

local ROLES = {
	keyword = { fg = c.purple },
	string = { fg = c.green },
	constant = { fg = c.ochre },
	call = { fg = c.blue },
	definition = { fg = c.blue, bold = true },
	type = { fg = c.teal },
	comment = { fg = c.grey },
	punctuation = { fg = c.grey },
	escape = { fg = c.red },
	variable = { fg = c.ink },
	-- a semantic token that leaves the Treesitter colour alone
	none = {},
}

local function check_syntax_groups()
	for role, names in
		vim.spairs({
			keyword = { "Statement", "Keyword", "Conditional", "Repeat", "Include", "StorageClass", "@keyword" },
			string = { "String", "@string" },
			constant = {
				"Constant",
				"Number",
				"Boolean",
				"@constant",
				"@constant.builtin",
				"@number",
				"@boolean",
				"@lsp.type.enumMember",
				"@lsp.typemod.variable.readonly.go",
			},
			call = {
				"Function",
				"@function.call",
				"@function.method.call",
				"@function.builtin",
				"@lsp.type.function",
				"@lsp.type.method",
			},
			definition = {
				"@function",
				"@function.method",
				"@lsp.typemod.function.definition",
				"@lsp.typemod.function.declaration",
				"@lsp.typemod.method.definition",
				"@lsp.typemod.method.declaration",
			},
			type = {
				"Type",
				"@type",
				"@type.builtin",
				"@type.definition",
				"@lsp.type.type",
				"@lsp.type.class",
				"@lsp.type.struct",
				"@lsp.type.interface",
				"@lsp.type.enum",
				"@lsp.type.typeParameter",
			},
			comment = { "Comment", "@comment" },
			punctuation = { "Delimiter", "@punctuation", "@punctuation.special" },
			escape = { "SpecialChar", "@string.escape" },
			variable = { "Identifier", "@variable", "@variable.parameter", "@variable.member", "@property", "@module" },
			none = {
				"@lsp.type.variable",
				"@lsp.type.parameter",
				"@lsp.type.property",
				"@lsp.type.namespace",
				"@lsp.type.string",
				"@lsp.type.number",
				"@lsp.type.comment",
				"@lsp.type.keyword",
				"@lsp.type.operator",
			},
		})
	do
		for _, name in ipairs(names) do
			expect_group(name, ROLES[role])
		end
	end
end

------------------------------------------
-- syntax on the sample files
------------------------------------------
-- { role, text of the line, token on it, semantic token type, its modifiers }
-- The Go tokens are the ones gopls sends for this file. The TypeScript ones
-- follow typescript-language-server's legend.
local SAMPLES = {
	["sample.go"] = {
		lang = "go",
		{ "comment", "// Lint reports", "Lint", "comment" },
		{ "keyword", "func Lint", "func", "keyword" },
		{ "keyword", "return nil", "return", "keyword" },
		{ "string", "fmt.Errorf(", "lint", "string" },
		{ "escape", "fmt.Errorf(", "\\t", "string" },
		{ "constant", "maxDepth = 8", "8", "number" },
		{ "constant", "maxDepth = 8", "maxDepth", "variable", { "definition", "readonly" } },
		{ "constant", "return nil", "nil", "variable", { "readonly", "defaultLibrary" } },
		{ "constant", "report(links, true)", "true", "variable", { "readonly", "defaultLibrary" } },
		-- only the language server knows that this name is a constant
		{ "constant", "depth > maxDepth", "maxDepth", "variable", { "readonly" }, lsp_only = true },
		{ "call", "fmt.Errorf(", "Errorf", "function" },
		{ "call", "report(links, true)", "report", "function" },
		{ "call", "append(", "append", "function", { "defaultLibrary" } },
		{ "definition", "func Lint", "Lint", "function", { "definition" } },
		{ "definition", ") Empty()", "Empty", "method", { "definition" } },
		{ "type", "type Page", "Page", "type", { "definition" } },
		{ "type", "func Lint", "error", "type", { "defaultLibrary" } },
		{ "punctuation", "func Lint", "(" },
		{ "punctuation", "fmt.Errorf(", "." },
		{ "punctuation", "func Lint", "{" },
		{ "variable", "report(links, true)", "links", "variable" },
		{ "variable", "fmt.Errorf(", "fmt", "namespace" },
	},
	["sample.ts"] = {
		lang = "typescript",
		{ "comment", "/** Load", "Load" },
		{ "keyword", "export async", "function" },
		{ "keyword", "const raw", "await" },
		{ "string", "readFile(path", "utf8" },
		{ "escape", "raw.split", "\\n" },
		{ "constant", "DEFAULT_LIMIT = 50", "50" },
		{ "constant", "DEFAULT_LIMIT = 50", "DEFAULT_LIMIT", "variable", { "declaration", "readonly" } },
		{ "constant", "=== true", "true" },
		{ "call", "readFile(path", "readFile", "function", { "async" } },
		{ "call", "raw.split", "split", "method", { "defaultLibrary" } },
		{ "call", "loadPage(name", "loadPage", "function", { "async" } },
		{ "definition", "export async", "loadPage", "function", { "declaration", "async" } },
		{ "definition", "open(name", "open", "method", { "declaration" } },
		{ "type", "interface", "LoadOptions", "interface", { "declaration" } },
		{ "type", "export async", "string", nil },
		{ "type", "export async", "Promise", "interface", { "defaultLibrary" } },
		{ "punctuation", "export async", "(" },
		{ "punctuation", "raw.split", ";" },
		{ "punctuation", "raw.split", "." },
		{ "variable", "const raw", "raw", "variable", { "declaration", "readonly" } },
		{ "variable", "const lines", "lines", "variable", { "declaration", "readonly" } },
	},
}

--- What is drawn at a byte position of the current buffer, all layers applied.
local function drawn_at(row, col)
	vim.api.nvim_win_set_cursor(0, { row, 0 })
	vim.cmd("normal! zz")
	vim.cmd("redraw!")
	local pos = vim.fn.screenpos(0, row, col)
	local cell = vim.api.nvim__inspect_cell(1, pos.row - 1, pos.col - 1)
	local hl = vim.deepcopy(cell[2] or {})
	hl.fg = hex(hl.foreground) or palette.foreground
	return hl, cell[1]
end

local function check_sample(file, sample)
	vim.cmd.edit(file)
	-- the plain run has no plugin to start Treesitter
	local parser = pcall(vim.treesitter.language.add, sample.lang)
		and #vim.api.nvim_get_runtime_file("parser/" .. sample.lang .. ".so", false) > 0
	if not parser then
		return say(("SKIP %s: no %s parser, positions not checked"):format(file, sample.lang))
	end
	if not full then
		vim.treesitter.start(0, sample.lang)
	end
	vim.treesitter.get_parser(0, sample.lang):parse(true)
	if not vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] then
		return expect(file .. " highlighter", "treesitter", "none")
	end

	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	local namespace = vim.api.nvim_create_namespace("paper_semantic_tokens")

	local function locate(line_text, token)
		for row, line in ipairs(lines) do
			local from = line:find(line_text, 1, true)
			if from then
				-- a name is matched whole: "raw" is not in "draw"
				local col = token:find("^%w+$") and line:find("%f[%w]" .. token .. "%f[%W]")
					or line:find(token, 1, true)
				return row, assert(col, token .. " is not on: " .. line)
			end
		end
		error(file .. " has no line with: " .. line_text)
	end

	local function check_position(entry, with_lsp)
		local role, line_text, token = entry[1], entry[2], entry[3]
		local row, col = locate(line_text, token)
		local hl, char = drawn_at(row, col)
		local what = ("%s:%d:%d %s %s%s"):format(file, row, col, role, token, with_lsp and " with LSP" or "")
		expect(what .. " cell", token:sub(1, 1), char)
		local function text(h)
			return "fg=" .. h.fg .. (h.bold and " bold" or "")
		end
		local expected, actual = text(ROLES[role]), text(hl)
		if expected ~= actual then
			local captures = vim.tbl_map(function(capture)
				return "@" .. capture.capture
			end, vim.treesitter.get_captures_at_pos(0, row - 1, col - 1))
			expect(what, expected, ("%s (%s)"):format(actual, table.concat(captures, " ")))
		end
	end

	for _, entry in ipairs(sample) do
		if not entry.lsp_only then
			check_position(entry, false)
		end
	end

	-- the same extmarks that vim.lsp.semantic_tokens would set
	for _, entry in ipairs(sample) do
		local kind = entry[4]
		if kind then
			local row, col = locate(entry[2], entry[3])
			local function mark(name, priority)
				vim.api.nvim_buf_set_extmark(0, namespace, row - 1, col - 1, {
					end_col = col - 1 + #entry[3],
					hl_group = name .. "." .. sample.lang,
					priority = priority,
				})
			end
			local base = vim.hl.priorities.semantic_tokens
			mark("@lsp.type." .. kind, base)
			for _, modifier in ipairs(entry[5] or {}) do
				mark("@lsp.mod." .. modifier, base + 1)
				mark(("@lsp.typemod.%s.%s"):format(kind, modifier), base + 2)
			end
		end
	end
	for _, entry in ipairs(sample) do
		if entry[4] then
			check_position(entry, true)
		end
	end
end

local function check_samples()
	for file, sample in vim.spairs(SAMPLES) do
		check_sample(file, sample)
	end
end

------------------------------------------
-- statusline
------------------------------------------
local MODES = {
	normal = c.blue,
	insert = c.green,
	visual = c.purple,
	replace = c.red,
	command = c.ochre,
}

local function check_statusline_theme()
	local theme = dofile(env.PAPER_CONFIG .. "/lua/lualine/themes/paper.lua")
	for mode, color in vim.spairs(MODES) do
		expect("lualine theme " .. mode .. " mode block", { fg = c.paper, bg = color, gui = "bold" }, theme[mode].a)
		for _, section in ipairs({ "b", "c" }) do
			expect(("lualine theme %s.%s bg"):format(mode, section), c.ink, theme[mode][section].bg)
		end
		expect(("lualine theme %s.b fg"):format(mode), c.paper, theme[mode].b.fg)
	end
end

local function check_statusline()
	for mode, color in vim.spairs(MODES) do
		expect_group("lualine_a_" .. mode, { fg = c.paper, bg = color, bold = true })
		expect_group("lualine_b_" .. mode, { fg = c.paper, bg = c.ink })
		expect_group("lualine_c_" .. mode, { fg = c.pale, bg = c.ink })
	end

	-- as drawn, with a split open: one bar, the full width, ink between blocks
	vim.cmd("vsplit")
	require("lualine").refresh({ force = true })
	vim.cmd("redraw!")
	local row = vim.o.lines - vim.o.cmdheight - 1
	local text, backgrounds = {}, {}
	for col = 0, vim.o.columns - 1 do
		local cell = vim.api.nvim__inspect_cell(1, row, col)
		text[#text + 1] = cell[1]
		backgrounds[hex((cell[2] or {}).background) or "default"] = true
	end
	expect("statusline mode text", "NORMAL", table.concat(text):match("^ (%u+) "))
	expect("statusline backgrounds", { [c.ink] = true, [c.blue] = true }, backgrounds)
	vim.cmd("only")
end

------------------------------------------
-- startup
------------------------------------------
local function check_messages(when)
	local messages = vim.trim(vim.api.nvim_exec2("messages", { output = true }).output)
	for _, line in ipairs(vim.split(messages, "\n", { trimempty = true })) do
		say(("FAIL %s: expected no message, actual %s"):format(when, line))
	end
	vim.cmd("messages clear")
	if messages == "" then
		expect(when .. " v:errmsg", "", vim.v.errmsg)
	end
	vim.v.errmsg = ""
end

local function luminance(color)
	local sum = 0
	for i, weight in ipairs({ 0.2126, 0.7152, 0.0722 }) do
		local v = tonumber(color:sub(2 * i, 2 * i + 1), 16) / 255
		sum = sum + weight * (v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4)
	end
	return sum
end

local function run()
	if not full then
		vim.o.termguicolors = true
		vim.cmd.colorscheme("paper")
	else
		-- headless Neovim has no UI, so the plugins that wait for one are told
		vim.api.nvim_exec_autocmds("UIEnter", {})
		expect("VeryLazy", true, (vim.wait(5000, function()
			return package.loaded["which-key"] ~= nil
		end)))
		vim.wait(200)
		check_messages("startup")
	end
	vim.o.columns, vim.o.lines = 160, 50
	-- the first call resets the highlight table; cells drawn after it are right
	vim.api.nvim__inspect_cell(1, 0, 0)

	expect("colors_name", "paper", vim.g.colors_name)
	expect("background", "light", vim.o.background)
	if full then
		expect("laststatus", 3, vim.o.laststatus)
		expect("fillchars", { eob = " ", diff = "╱" }, vim.opt.fillchars:get())
		expect("catppuccin loaded", false, package.loaded["catppuccin"] ~= nil)
	else
		check_palette_module()
		check_no_stray_colours()
		check_statusline_theme()
	end

	if shared then
		-- after the samples, so that groups set by plugins as they load count
		check_samples()
		check_editor_groups()
		check_syntax_groups()
		check_terminal_colours()
		local a, b = luminance(c.selection), luminance(c.grey)
		say(
			("INFO comment grey %s on selection %s: contrast %.2f:1 (AA text is 4.5:1)"):format(
				c.grey,
				c.selection,
				(a + 0.05) / (b + 0.05)
			)
		)
	end
	if full then
		check_statusline()
		vim.wait(200)
		check_messages("opening files")
	end
end

local function main()
	local ok, err = xpcall(run, debug.traceback)
	if not ok then
		say("FAIL check.lua: expected no error, actual " .. err)
	end
	say("DONE")
	out:close()
	-- leave without VimLeave, so that no plugin saves a session
	os.exit(0)
end

-- a prompt or an endless loop must not hang the caller
vim.defer_fn(function()
	say("FAIL " .. env.PAPER_CHECK .. " run: expected to finish in 60 s, actual timed out")
	out:close()
	os.exit(1)
end, 60000)

if vim.v.vim_did_enter == 1 then
	main()
else
	vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = vim.schedule_wrap(main) })
end
