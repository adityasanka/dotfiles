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

-- 'autochdir' is on, so later on the current directory is another one
local WORK = vim.fn.getcwd()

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

--- Any other colour is a default of Neovim or of a plugin that the colourscheme
--- forgot.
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
		-- and file icons, which have the colours of their logos
		if not name:find("^RedrawDebug") and not name:find("^Nvim") and not name:find("^DevIcon") then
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
-- contrast
------------------------------------------
local function luminance(color)
	local sum = 0
	for i, weight in ipairs({ 0.2126, 0.7152, 0.0722 }) do
		local v = tonumber(color:sub(2 * i, 2 * i + 1), 16) / 255
		sum = sum + weight * (v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4)
	end
	return sum
end

local function contrast(a, b)
	a, b = luminance(a), luminance(b)
	return (math.max(a, b) + 0.05) / (math.min(a, b) + 0.05)
end

-- Ghostty's minimum-contrast: text below it is drawn in black or white
local MIN_CONTRAST = 2.5

-- Groups that colour no text. A group that links to one of these is exempt too.
local NOT_TEXT = {
	-- lines
	"WinSeparator",
	"FloatBorder",
	"PmenuBorder",
	"TelescopeBorder",
	"BlinkCmpMenuBorder",
	"BlinkCmpDocBorder",
	"BlinkCmpDocSeparator",
	"BlinkCmpSignatureHelpBorder",
	"WhichKeyBorder",
	-- the hatching of filler lines in a diff
	"DiffDelete",
	"DiffviewDiffDelete",
	"DiffviewDiffDeleteDim",
	-- invisible on purpose
	"EndOfBuffer",
	"ZenBg",
	"Ignore",
	"@markup.heading.1.delimiter.vimdoc",
	"@markup.heading.2.delimiter.vimdoc",
}

--- Text in a group that links to DiffDelete would be as pale as the filler lines
--- and pass as exempt.
local function check_filler_links()
	for _, name in ipairs(vim.fn.getcompletion("", "highlight")) do
		if vim.api.nvim_get_hl(0, { name = name }).link == "DiffDelete" then
			say(("FAIL %s: expected its own colours, actual a link to DiffDelete, the filler lines"):format(name))
		end
	end
end

local function expect_contrast(what, least, text, background)
	local ratio = contrast(text or c.ink, background)
	if ratio < least then
		say(("FAIL %s contrast: expected at least %.1f:1, actual %.2f:1"):format(what, least, ratio))
	end
end

--- The groups that people read at length or must not miss, where the general
--- floor is too low.
local function check_reading_contrast()
	expect_contrast("DiagnosticUnnecessary on the cursor line", 4.5, group("DiagnosticUnnecessary").fg, c.cursorline)
	expect_contrast("help link", 4.5, group("@markup.link.vimdoc").fg, c.paper)
	for _, severity in ipairs({ "Error", "Warn", "Info", "Hint" }) do
		local name = "DiagnosticVirtualText" .. severity
		expect_contrast(name .. " on the cursor line", 4.5, group(name).fg, c.cursorline)
	end
	for name, selected in pairs({
		TelescopeMatching = "TelescopeSelection",
		TelescopeResultsComment = "TelescopeSelection",
		BlinkCmpLabelMatch = "BlinkCmpMenuSelection",
	}) do
		expect_contrast(name .. " on a selected row", MIN_CONTRAST, group(name).fg, group(selected).bg or c.float)
	end
end

--- Every group with a foreground, on its own background, or on the page and the
--- cursor line if it has none.
local function check_text_contrast()
	local function target(name)
		local link = vim.api.nvim_get_hl(0, { name = name }).link
		return link and target(link) or name
	end
	for _, name in ipairs(vim.fn.getcompletion("", "highlight")) do
		-- the same groups that check_no_stray_colours leaves out
		local skipped = name:find("^RedrawDebug") or name:find("^Nvim") or name:find("^DevIcon")
		local hl = group(name)
		if hl.fg and not skipped and not vim.list_contains(NOT_TEXT, target(name)) then
			for _, background in ipairs(hl.bg and { hl.bg } or { c.paper, c.cursorline }) do
				local ratio = contrast(hl.fg, background)
				if ratio < MIN_CONTRAST then
					say(
						("FAIL %s contrast: expected at least %.1f:1, actual %.2f:1 (%s on %s)"):format(
							name,
							MIN_CONTRAST,
							ratio,
							hl.fg,
							background
						)
					)
				end
			end
		end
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
			WinSeparator = { fg = c.pale },
			NonText = { fg = c.ghost },
			Whitespace = { fg = c.ghost },
			SpecialKey = { fg = c.ghost },
			EndOfBuffer = { fg = c.paper },
			Visual = { bg = c.selection },
			Search = { fg = c.ink, bg = c.search },
			CurSearch = { fg = c.paper, bg = c.ochre },
			IncSearch = { fg = c.paper, bg = c.ochre },
			MatchParen = { bold = true, underline = true },
			SignColumn = { fg = c.grey, bg = c.paper },
			ColorColumn = { bg = c.cursorline },
			Folded = { fg = c.grey, bg = c.cursorline },
			StatusLine = { fg = c.ink, bg = c.tint },
			StatusLineNC = { fg = c.grey, bg = c.tint },
			TabLine = { fg = c.grey, bg = c.tint },
			TabLineFill = { fg = c.grey, bg = c.tint },
			TabLineSel = { fg = c.blue, bg = c.tint, bold = true },
			WinBar = { fg = c.ink, bg = c.paper, bold = true },
			WinBarNC = { fg = c.grey, bg = c.paper },
			Pmenu = { fg = c.ink, bg = c.float },
			PmenuSel = { fg = c.ink, bg = c.selection, bold = true },
			NormalFloat = { fg = c.ink, bg = c.float },
			FloatBorder = { fg = c.pale, bg = c.float },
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
			DiffDelete = { fg = c.pale },
			DiffText = { bg = c.diff_text },
		})
	do
		expect_group(name, hl)
	end
end

------------------------------------------
-- floats, diagnostics, diff and git signs
------------------------------------------
local function check_interface_groups()
	local expected = {
		FloatTitle = { fg = c.ink, bg = c.float, bold = true },
		FloatFooter = { fg = c.grey, bg = c.float },
		PmenuBorder = { fg = c.pale, bg = c.float },
		Added = { fg = c.green },
		Changed = { fg = c.blue },
		Removed = { fg = c.red },
		DiagnosticUnnecessary = { fg = c.grey },
		["@markup.link.vimdoc"] = { fg = c.blue, underline = true },
	}
	for severity, color in pairs({ Error = c.red, Warn = c.ochre, Info = c.blue, Hint = c.teal }) do
		for _, part in ipairs({ "", "Sign", "Floating", "VirtualText", "VirtualLines" }) do
			expected["Diagnostic" .. part .. severity] = { fg = color }
		end
		expected["DiagnosticUnderline" .. severity] = { sp = color, undercurl = true }
	end
	for name, hl in vim.spairs(expected) do
		expect_group(name, hl)
	end
end

-- One table per plugin. The run without plugins proves that the colourscheme
-- defines these; the run with every plugin loaded, that nothing replaces them.
local function plugin_groups()
	local panel = { fg = c.ink, bg = c.paper }
	local float = { fg = c.ink, bg = c.float }
	local border = { fg = c.pale, bg = c.float }
	local title = { fg = c.ink, bg = c.float, bold = true }
	local match = { fg = c.blue, bold = true }
	local selected = { bg = c.selection, bold = true }
	local marked = { bg = c.selection }
	local groups = {
		telescope = {
			TelescopeNormal = float,
			TelescopeBorder = border,
			TelescopeTitle = title,
			TelescopeSelection = selected,
			TelescopeSelectionCaret = { fg = c.blue, bg = c.selection, bold = true },
			TelescopeMatching = match,
			TelescopePromptPrefix = match,
			TelescopePromptCounter = { fg = c.grey },
			TelescopePreviewLine = marked,
			TelescopeResultsComment = { fg = c.grey },
			TelescopeResultsDiffDelete = { fg = c.red },
		},
		["blink.cmp"] = {
			BlinkCmpMenu = float,
			BlinkCmpMenuBorder = border,
			BlinkCmpMenuSelection = selected,
			BlinkCmpLabel = { fg = c.ink },
			BlinkCmpLabelMatch = match,
			BlinkCmpDoc = float,
			BlinkCmpDocBorder = border,
			BlinkCmpSignatureHelpBorder = border,
			BlinkCmpGhostText = { fg = c.ghost },
			BlinkCmpKindFunction = { fg = c.blue },
			BlinkCmpKindStruct = { fg = c.teal },
			BlinkCmpKindConstant = { fg = c.ochre },
			BlinkCmpKindKeyword = { fg = c.purple },
			BlinkCmpKindVariable = { fg = c.ink },
		},
		trouble = {
			TroubleNormal = panel,
			TroubleText = { fg = c.ink },
			TroubleFilename = { fg = c.ink, bold = true },
			TroubleCount = { fg = c.grey },
			TroubleSource = { fg = c.grey },
			TroubleCode = { fg = c.grey },
			TroublePos = { fg = c.grey },
			TroubleIndent = { fg = c.grey },
			TroubleIconFunction = { fg = c.blue },
		},
		oil = {
			OilDir = { fg = c.blue, bold = true },
			OilDirIcon = { fg = c.blue },
			OilFile = { fg = c.ink },
			OilHidden = { fg = c.grey },
			OilDirHidden = { fg = c.grey },
			OilFileHidden = { fg = c.grey },
			OilCreate = { fg = c.green },
			OilDelete = { fg = c.red },
			OilMove = { fg = c.ochre },
			OilCopy = { fg = c.teal },
			OilChange = { fg = c.blue },
		},
		diffview = {
			DiffviewDiffAdd = { bg = c.diff_add },
			DiffviewDiffChange = { bg = c.diff_change },
			DiffviewDiffText = { bg = c.diff_text },
			DiffviewDiffAddAsDelete = { bg = c.diff_delete },
			DiffviewDiffDelete = { fg = c.pale },
			DiffviewDiffDeleteDim = { fg = c.pale },
			DiffviewFilePanelTitle = { fg = c.ink, bold = true },
			DiffviewFilePanelRootPath = { fg = c.grey },
			DiffviewFilePanelCounter = { fg = c.grey },
			DiffviewFilePanelFileName = { fg = c.ink },
			DiffviewFilePanelSelected = { fg = c.ink, bold = true },
			DiffviewFilePanelPath = { fg = c.grey },
			DiffviewFilePanelInsertions = { fg = c.green },
			DiffviewFilePanelDeletions = { fg = c.red },
			DiffviewStatusAdded = { fg = c.green },
			DiffviewStatusModified = { fg = c.blue },
			DiffviewStatusDeleted = { fg = c.red },
		},
		["which-key"] = {
			WhichKey = match,
			WhichKeyNormal = float,
			WhichKeyBorder = border,
			WhichKeyTitle = title,
			WhichKeyGroup = { fg = c.purple },
			WhichKeyDesc = { fg = c.ink },
			WhichKeySeparator = { fg = c.grey },
		},
		["todo-comments"] = {},
		alpha = {
			AlphaHeader = { fg = c.ink },
			AlphaButtons = { fg = c.ink },
			AlphaShortcut = match,
			AlphaFooter = { fg = c.grey },
		},
		aerial = {
			AerialNormal = { fg = c.ink },
			AerialLine = marked,
			AerialGuide = { fg = c.grey },
			AerialFunctionIcon = { fg = c.blue },
			AerialMethodIcon = { fg = c.blue },
			AerialStructIcon = { fg = c.teal },
			AerialConstantIcon = { fg = c.ochre },
		},
		gitsigns = {
			GitSignsCurrentLineBlame = { fg = c.ghost },
			GitSignsAddPreview = { bg = c.diff_add },
			GitSignsDeletePreview = { bg = c.diff_delete },
			GitSignsChangeInline = { bg = c.diff_text },
		},
		["zen-mode"] = { ZenBg = { fg = c.paper, bg = c.paper } },
		mason = {
			LazyNormal = float,
			MasonNormal = float,
			MasonHeader = { fg = c.paper, bg = c.ink, bold = true },
			MasonHighlight = { fg = c.blue },
			MasonMuted = { fg = c.grey },
		},
	}
	for sign, color in pairs({
		Add = c.green,
		Untracked = c.green,
		Change = c.blue,
		Changedelete = c.blue,
		Delete = c.red,
		Topdelete = c.red,
	}) do
		groups.gitsigns["GitSigns" .. sign] = { fg = color }
		groups.gitsigns["GitSignsStaged" .. sign] = { fg = c.ghost }
	end
	for keyword, color in pairs({
		FIX = c.red,
		TODO = c.blue,
		HACK = c.ochre,
		WARN = c.ochre,
		PERF = c.purple,
		TEST = c.purple,
		NOTE = c.teal,
	}) do
		groups["todo-comments"]["TodoBg" .. keyword] = { fg = color, bold = true, reverse = true }
		groups["todo-comments"]["TodoFg" .. keyword] = { fg = color }
		groups["todo-comments"]["TodoSign" .. keyword] = { fg = color }
	end
	return groups
end

local function check_plugin_groups()
	for plugin, groups in vim.spairs(plugin_groups()) do
		for name, hl in vim.spairs(groups) do
			expect(plugin .. " " .. name, style(hl), style(group(name)))
		end
	end
end

local function load_every_plugin()
	require("lazy").load({ plugins = vim.tbl_keys(require("lazy.core.config").plugins) })
	-- sets itself up on first use
	require("aerial").sync_load()
	-- defines its groups only when its window opens
	require("mason.ui.colors")
	vim.wait(300)
end

local SINGLE = { "┌", "─", "┐", "│", "┘", "─", "└", "│" }

--- The characters of a window's border, without their highlight groups.
local function border_of(win)
	return vim.tbl_map(function(part)
		return type(part) == "table" and part[1] or part
	end, vim.api.nvim_win_get_config(win).border or {})
end

local function check_borders()
	expect("winborder", "single", vim.o.winborder)
	expect("blink.cmp menu border", "single", require("blink.cmp.config").completion.menu.border)
	expect("blink.cmp docs border", "single", require("blink.cmp.config").completion.documentation.window.border)
	expect("aerial float border", "single", require("aerial.config").float.border)
	expect("lazy border", "single", require("lazy.core.config").options.ui.border)
	expect("which-key border", { "─", "─", "─", " ", "", "", "", " " }, require("which-key.config").win.border)

	-- a real hover and a real diagnostic float
	local _, hover = vim.lsp.util.open_floating_preview({ "hover" }, "markdown", {})
	expect("hover border", SINGLE, border_of(hover))
	vim.api.nvim_win_close(hover, true)
	local namespace = vim.api.nvim_create_namespace("paper_diagnostics")
	vim.api.nvim_win_set_cursor(0, { 1, 0 })
	vim.diagnostic.set(namespace, 0, {
		{ lnum = 0, col = 0, end_col = 2, message = "a problem", severity = vim.diagnostic.severity.WARN },
	})
	local _, float = vim.diagnostic.open_float()
	expect("diagnostic float border", SINGLE, float and border_of(float) or "no float")
	if float then
		vim.api.nvim_win_close(float, true)
	end
	vim.diagnostic.reset(namespace, 0)

	-- telescope draws its border as text in a window of its own
	require("telescope.builtin").find_files({ cwd = vim.fn.getcwd() })
	vim.wait(500)
	vim.cmd("redraw!")
	local corners = {}
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		local first = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, 1, false)[1] or ""
		local corner = vim.fn.strcharpart(first, 0, 1)
		if corner:find("^[┌╭╔]") then
			corners[#corners + 1] = corner
		end
	end
	expect("telescope corners", { "┌", "┌", "┌" }, corners)
	require("telescope.actions").close(vim.api.nvim_get_current_buf())
end

local ROLES = {
	keyword = { fg = c.purple },
	string = { fg = c.green },
	constant = { fg = c.ochre },
	call = { fg = c.ink },
	-- legacy syntax does not tell a call from a definition
	["function"] = { fg = c.blue },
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
			["function"] = { "Function" },
			call = { "@function.call", "@function.method.call", "@function.builtin", "@constructor.go" },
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
				"@lsp.type.function",
				"@lsp.type.method",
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
	terminal = c.green,
}

local function check_statusline_theme()
	local theme = dofile(env.PAPER_CONFIG .. "/lua/lualine/themes/paper.lua")
	local quiet = { fg = c.grey, bg = c.tint }
	for mode, color in vim.spairs(MODES) do
		expect("lualine theme " .. mode .. " mode text", { fg = color, bg = c.tint, gui = "bold" }, theme[mode].a)
		for _, section in ipairs({ "b", "c", "x", "y", "z" }) do
			expect(("lualine theme %s.%s"):format(mode, section), quiet, theme[mode][section])
		end
	end
	for _, section in ipairs({ "a", "b", "c", "x", "y", "z" }) do
		expect("lualine theme inactive." .. section, quiet, theme.inactive[section])
	end
end

--- The cells of a screen row: text, and the style of each character. A float is
--- drawn on a grid of its own.
local function drawn_row(row, from, to, grid)
	local text, styles = {}, {}
	for col = from or 0, to or vim.o.columns - 1 do
		local cell = vim.api.nvim__inspect_cell(grid or 1, row, col)
		local hl = cell[2] or {}
		text[#text + 1] = cell[1]
		styles[#styles + 1] = {
			fg = hex(hl.foreground) or palette.foreground,
			bg = hex(hl.background) or palette.background,
			bold = hl.bold,
		}
	end
	return table.concat(text), styles, text
end

--- Expects `part` in a drawn row, every character of it in one style.
local function expect_drawn(what, row, part, hl, width, grid)
	local _, styles, cells = drawn_row(row, 0, width and width - 1, grid)
	local length = vim.fn.strchars(part)
	for first = 1, #cells - length + 1 do
		if table.concat(cells, "", first, first + length - 1) == part then
			for i = first, first + length - 1 do
				if cells[i] ~= " " and style(styles[i]) ~= style(hl) then
					return expect(what .. " " .. part, style(hl), style(styles[i]))
				end
			end
			return
		end
	end
	expect(what, part, table.concat(cells))
end

local function redraw_statusline()
	require("lualine").refresh({ force = true })
	vim.cmd("redraw!")
	return vim.o.lines - vim.o.cmdheight - 1
end

local function check_statusline()
	local quiet = { fg = c.grey, bg = c.tint }
	for mode, color in vim.spairs(MODES) do
		expect_group("lualine_a_" .. mode, { fg = color, bg = c.tint, bold = true })
		expect_group("lualine_b_" .. mode, quiet)
		expect_group("lualine_c_" .. mode, quiet)
	end

	-- as drawn, with a split open, in a file deep in a repository
	local repository = vim.fn.getcwd() .. "/repository"
	vim.fn.mkdir(repository .. "/.git", "p")
	vim.fn.writefile({ "ref: refs/heads/main" }, repository .. "/.git/HEAD")
	vim.fn.mkdir(repository .. "/pkg/lint", "p")
	vim.fn.writefile({ "one", "two" }, repository .. "/pkg/lint/100%.txt")
	vim.cmd.edit(vim.fn.fnameescape(repository .. "/pkg/lint/100%.txt"))
	vim.cmd("vsplit")
	local severity = vim.diagnostic.severity
	local namespace = vim.api.nvim_create_namespace("paper_diagnostics")
	local function diagnose(...)
		vim.diagnostic.set(
			namespace,
			0,
			vim.tbl_map(function(level)
				return { lnum = 0, col = 0, message = "a problem", severity = level }
			end, { ... })
		)
	end
	diagnose(severity.ERROR, severity.WARN, severity.WARN, severity.INFO, severity.HINT)
	vim.api.nvim_buf_set_lines(0, 0, 1, false, { "changed" })
	vim.wait(200)
	local row = redraw_statusline()

	local text, styles = drawn_row(row)
	local expected_left = " NORMAL   pkg/lint/100%.txt [+]  E1 W2 I1 H1 "
	expect("statusline left side", expected_left, text:sub(1, #expected_left))
	expect("statusline right side", "\u{f418} main        1:1  Top ", text:match("\u{f418}.*$"))
	local backgrounds = {}
	for _, cell in ipairs(styles) do
		backgrounds[cell.bg] = true
	end
	expect("statusline backgrounds", { [c.tint] = true }, backgrounds)
	expect_drawn("statusline mode", row, "NORMAL", { fg = c.blue, bg = c.tint, bold = true })
	expect_drawn("statusline directory", row, "pkg/lint/", quiet)
	expect_drawn("statusline file name", row, "100%.txt", { fg = c.ink, bg = c.tint, bold = true })
	expect_drawn("statusline modified mark", row, "[+]", { fg = c.ochre, bg = c.tint, bold = true })
	expect_drawn("statusline errors", row, "E1", { fg = c.red, bg = c.tint, bold = true })
	expect_drawn("statusline warnings", row, "W2", { fg = c.ochre, bg = c.tint, bold = true })
	expect_drawn("statusline infos", row, "I1", { fg = c.blue, bg = c.tint, bold = true })
	expect_drawn("statusline hints", row, "H1", { fg = c.teal, bg = c.tint, bold = true })
	expect_drawn("statusline branch", row, "\u{f418} main", quiet)
	expect_drawn("statusline position", row, "1:1  Top", quiet)

	-- only severities that occur, and the same letters in the gutter
	diagnose(severity.WARN)
	vim.cmd("silent undo")
	vim.bo.readonly = true
	row = redraw_statusline()
	text = drawn_row(row)
	expected_left = " NORMAL   pkg/lint/100%.txt [RO]  W1  "
	expect("statusline with one warning", expected_left, text:sub(1, #expected_left))
	expect_drawn("statusline read-only mark", row, "[RO]", quiet)
	vim.bo.readonly = false
	for letter, sign in pairs({
		E = { severity.ERROR, c.red },
		W = { severity.WARN, c.ochre },
		I = { severity.INFO, c.blue },
		H = { severity.HINT, c.teal },
	}) do
		diagnose(sign[1])
		vim.cmd("redraw!")
		local position = vim.api.nvim_win_get_position(0)
		local gutter, gutter_styles = drawn_row(position[1] + 1, position[2], position[2] + 1)
		expect("sign " .. letter, letter .. " ", gutter)
		expect("sign " .. letter .. " colour", sign[2], gutter_styles[1].fg)
	end
	vim.diagnostic.reset(namespace, 0)
	vim.cmd("only")

	-- a long path gives way in a narrow window; the file name stays whole
	local deep = "internal/services/knowledge/indexing/pipelines"
	vim.fn.mkdir(repository .. "/" .. deep, "p")
	vim.cmd.edit(vim.fn.fnameescape(repository .. "/" .. deep .. "/incremental_reindex_worker.go"))
	vim.bo.modified = true
	diagnose(severity.ERROR, severity.WARN, severity.HINT)
	for columns, path in pairs({
		[160] = "i/s/k/i/pipelines/incremental_reindex_worker.go [+]  E1 W1 H1 ",
		[80] = "…/incremental_reindex_worker.go [+]  E1 W1 H1 ",
	}) do
		vim.o.columns = columns
		text = drawn_row(redraw_statusline())
		expected_left = " NORMAL   " .. path
		expect(("statusline in %d columns"):format(columns), expected_left, text:sub(1, #expected_left))
		expect(("statusline branch in %d columns"):format(columns), columns >= 100, text:find("\u{f418}") ~= nil)
	end
	vim.o.columns = 160
	vim.bo.modified = false
	vim.diagnostic.reset(namespace, 0)

	-- buffers that are not files
	for _, command in ipairs({ "enew", "help", "terminal", "copen", "Oil", "Alpha" }) do
		local ok, err = pcall(vim.cmd, command)
		expect("statusline with " .. command, true, ok or err)
		vim.wait(100)
		expect("statusline with " .. command .. " mode", "NORMAL", drawn_row(redraw_statusline()):match("^ (%u+) "))
		vim.cmd("silent! only")
	end
	vim.cmd.edit(WORK .. "/sample.go")
end

local function check_file_path()
	local shorten = require("core.file_path").shorten
	local path = "lua/plugins/ui/status-line.lua"
	for _, case in ipairs({
		{ path, 30, "lua/plugins/ui/", "status-line.lua" },
		{ path, 29, "l/p/ui/", "status-line.lua" },
		{ path, 21, "…/ui/", "status-line.lua" },
		{ path, 19, "…/", "status-line.lua" },
		{ path, 5, "…/", "status-line.lua" },
		{ ".config/nvim/init.lua", 16, ".c/nvim/", "init.lua" },
		{ "init.lua", 4, "", "init.lua" },
	}) do
		local directory, name = shorten(case[1], case[2])
		expect(("path %s in %d cells"):format(case[1], case[2]), { case[3], case[4] }, { directory, name })
	end
end

------------------------------------------
-- splits
------------------------------------------
local function check_splits()
	local label = "%=%{v:lua.require'core.windows'.label()} "
	local function bars()
		vim.wait(50)
		return vim.tbl_map(function(win)
			return vim.wo[win].winbar
		end, vim.api.nvim_tabpage_list_wins(0))
	end
	vim.cmd("silent! only")
	vim.cmd.edit("sample.go")
	expect("window labels, one window", { "" }, bars())
	vim.cmd.vsplit("sample.ts")
	expect("window labels, two files", { label, label }, bars())
	vim.cmd("redraw!")

	-- the focused window is on the right
	local right = vim.api.nvim_win_get_position(0)
	local left_text = drawn_row(right[1], 0, right[2] - 2)
	local right_text = drawn_row(right[1], right[2])
	expect("window label, left", "sample.go ", left_text:match("%S+ $"))
	expect("window label, right", "sample.ts ", right_text:match("%S+ $"))
	expect_drawn("window label, unfocused", right[1], "sample.go", { fg = c.grey, bg = c.paper })
	expect_drawn("window label, focused", right[1], "sample.ts", { fg = c.ink, bg = c.paper, bold = true })
	expect_drawn("window separator", right[1] + 1, "│", { fg = c.pale, bg = c.paper })

	-- rows with a cursor line, by the background of the last text column
	local function cursor_lines(last_column)
		local count = 0
		for row = right[1] + 1, right[1] + 10 do
			local _, styles = drawn_row(row, last_column, last_column)
			count = count + (styles[1].bg == c.cursorline and 1 or 0)
		end
		return count
	end
	-- the second line, because the first one wraps
	vim.cmd("windo normal! 2G")
	vim.wait(50)
	vim.cmd("redraw!")
	expect(
		"cursor lines, right window focused",
		{ 0, 1 },
		{ cursor_lines(right[2] - 2), cursor_lines(vim.o.columns - 1) }
	)
	vim.cmd("wincmd h")
	vim.wait(50)
	vim.cmd("redraw!")
	expect(
		"cursor lines, left window focused",
		{ 1, 0 },
		{ cursor_lines(right[2] - 2), cursor_lines(vim.o.columns - 1) }
	)
	-- the options of an unfocused window must not come along with its buffer
	vim.cmd.edit("sample.ts")
	vim.wait(50)
	expect("cursor line after opening the other buffer", "both", vim.wo.cursorlineopt)
	vim.cmd.edit("sample.go")
	-- switched off on purpose stays off
	vim.wo.cursorline = false
	vim.cmd("wincmd l")
	vim.wait(50)
	vim.cmd("wincmd h")
	vim.wait(50)
	expect("cursor line switched off by hand", false, vim.wo.cursorline)
	vim.wo.cursorline = true

	-- floats start as a copy of the window, but without its label
	local config = { relative = "editor", row = 1, col = 1, width = 9, height = 3, style = "minimal" }
	local float = vim.api.nvim_open_win(0, false, config)
	expect("window label of a float", "", vim.wo[float].winbar)
	vim.api.nvim_win_close(float, true)
	require("telescope.builtin").find_files({ cwd = vim.fn.getcwd() })
	vim.wait(500)
	local seen = {}
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if vim.api.nvim_win_get_config(win).relative ~= "" then
			seen[vim.wo[win].winbar] = true
		end
	end
	expect("window labels of the picker", { [""] = true }, seen)
	require("telescope.actions").close(vim.api.nvim_get_current_buf())
	vim.wait(50)

	-- both sides of a diff start on the same row
	vim.cmd("windo diffthis")
	expect("window labels, diff of two files", { label, label }, bars())
	vim.cmd("windo diffoff")
	vim.cmd("rightbelow vnew")
	vim.bo.buftype = "nofile"
	vim.cmd("diffthis | wincmd h | diffthis")
	expect("window labels, diff against a plugin's buffer", { label, "", "" }, bars())
	vim.cmd("diffoff!")

	vim.cmd("only")
	expect("window labels, one window left", { "" }, bars())
	vim.cmd("rightbelow vnew")
	vim.bo.buftype = "nofile"
	expect("window labels, one file and a panel", { "", "" }, bars())
	vim.cmd("only")
end

local function check_labels()
	local label = require("core.windows").label
	local function file(path)
		vim.fn.mkdir(vim.fs.dirname(WORK .. "/" .. path), "p")
		vim.fn.writefile({ "text" }, WORK .. "/" .. path)
		return vim.fn.fnameescape(WORK .. "/" .. path)
	end
	--- The label of each split of two files, from the function and as drawn.
	local function expect_labels(what, left, right, expected)
		vim.cmd("silent! only")
		vim.cmd.edit(file("labels/start.txt"))
		vim.cmd("vsplit")
		vim.cmd("wincmd h")
		vim.cmd.edit(file(left))
		vim.cmd("wincmd l")
		vim.wait(50)
		-- the label on the left must follow what is opened on the right
		vim.cmd("redraw")
		vim.cmd.edit(file(right))
		vim.wait(50)
		vim.cmd("redraw")
		local wins = vim.api.nvim_tabpage_list_wins(0)
		local actual, drawn = {}, {}
		for i, win in ipairs(wins) do
			actual[i] = vim.api.nvim_win_call(win, label)
			local position = vim.api.nvim_win_get_position(win)
			local last = position[2] + vim.api.nvim_win_get_width(win) - 1
			drawn[i] = vim.trim(drawn_row(position[1], position[2], last))
		end
		expect("window labels, " .. what, expected, actual)
		expect("window labels as drawn, " .. what, expected, drawn)
	end
	expect_labels("same name", "labels/one/same.txt", "labels/two/same.txt", { "one/same.txt", "two/same.txt" })
	expect_labels("different names", "labels/one/same.txt", "labels/two/other.txt", { "same.txt", "other.txt" })
	expect_labels("one name ends in the other", "labels/me.txt", "labels/same.txt", { "me.txt", "same.txt" })
	expect_labels("same file twice", "labels/one/same.txt", "labels/one/same.txt", { "same.txt", "same.txt" })
	expect_labels(
		"same directory name too",
		"labels/one/in/same.txt",
		"labels/two/in/same.txt",
		{ "one/in/same.txt", "two/in/same.txt" }
	)
	expect_labels("a percent sign", "labels/100%.txt", "labels/%f.txt", { "100%.txt", "%f.txt" })

	-- names as the plugins give them; an earlier revision beside the file itself
	vim.cmd("silent! only")
	vim.cmd.edit(file("labels/one/same.txt"))
	vim.cmd("vnew")
	for name, expected in
		vim.spairs({
			["gitsigns:///repo/.git//:0:labels/one/same.txt"] = "same.txt (old)",
			["gitsigns:///repo/.git//:0:same.txt"] = "same.txt (old)",
			["gitsigns:///repo/.git//HEAD~:labels/one/same.txt"] = "same.txt (old)",
			["diffview:///repo/.git/:0:/labels/one/same.txt"] = "same.txt (old)",
			["fugitive:///repo/.git//0123abc/labels/one/same.txt"] = "same.txt (old)",
			["diffview:///panels/1/DiffviewFilePanel"] = "DiffviewFilePanel",
			["diffview://null"] = "null",
			["oil:///repo/labels/"] = "labels/",
			["term:///repo//123:/bin/zsh"] = "zsh",
		})
	do
		vim.api.nvim_buf_set_name(0, name)
		expect("window label of " .. name, expected, label())
		vim.cmd("wincmd p")
		expect("window label beside " .. name, "same.txt", label())
		vim.cmd("wincmd p")
	end
	vim.cmd("bwipeout!")
	vim.cmd("enew")
	expect("window label of a new buffer", "[No Name]", label())
	vim.cmd.edit("oil://" .. WORK .. "/labels/")
	vim.wait(200)
	expect("window label of an oil buffer", { "oil", "labels/" }, { vim.bo.filetype, label() })
	vim.cmd("terminal")
	expect("window label of a terminal", { "terminal", vim.fn.expand("%:t") }, { vim.bo.buftype, label() })
	vim.cmd("bwipeout!")

	-- a session saved before the label and the sign column changed
	vim.cmd("silent! only")
	vim.cmd.edit(file("labels/one/same.txt"))
	vim.api.nvim_set_option_value("winbar", "%=%t ", { scope = "local" })
	vim.api.nvim_set_option_value("signcolumn", "yes", { scope = "local" })
	local session = vim.fn.fnameescape(WORK .. "/session.vim")
	vim.cmd("mksession! " .. session)
	vim.cmd("enew")
	vim.cmd("silent source " .. session)
	vim.wait(50)
	expect("options after an old session", { "", "yes:2" }, { vim.wo.winbar, vim.wo.signcolumn })
end

------------------------------------------
-- diff against an earlier revision
------------------------------------------
local function check_diff_colours()
	local MAPPING = "DiffAdd:GitSignsDeletePreview"
	local repository = WORK .. "/revision"
	local path = repository .. "/file.txt"
	vim.fn.mkdir(repository)
	vim.fn.writefile({ "one", "deleted", "two", "three" }, path)
	for _, arguments in ipairs({
		{ "init", "-q" },
		{ "add", "." },
		{ "-c", "user.name=paper", "-c", "user.email=paper@localhost", "commit", "-q", "-m", "one" },
	}) do
		vim.system(vim.list_extend({ "git", "-C", repository }, arguments)):wait()
	end
	vim.fn.writefile({ "one", "two", "added", "three" }, path)

	vim.cmd("silent! only")
	vim.cmd.edit(vim.fn.fnameescape(path))
	vim.wait(3000, function()
		return vim.b.gitsigns_head ~= nil
	end)
	vim.wait(100)
	require("gitsigns").diffthis()
	vim.wait(3000, function()
		return #vim.api.nvim_tabpage_list_wins(0) == 2
	end)
	vim.wait(200)
	local wins = vim.api.nvim_tabpage_list_wins(0)
	if #wins ~= 2 then
		return expect("windows of a gitsigns diff", 2, #wins)
	end
	local old, new = wins[1], wins[2]
	local name = vim.api.nvim_buf_get_name(vim.api.nvim_win_get_buf(old))
	expect("gitsigns diff, left window", "gitsigns://", name:sub(1, #"gitsigns://"))
	expect("gitsigns diff, winhighlight", { MAPPING, "" }, { vim.wo[old].winhighlight, vim.wo[new].winhighlight })
	-- the rows of the diff: one, deleted, two, added, three
	vim.cmd("redraw!")
	local function drawn(win, line)
		local position = vim.api.nvim_win_get_position(win)
		-- the last column: no text there, only the tint or the hatching
		local column = position[2] + vim.api.nvim_win_get_width(win) - 1
		local _, styles, cells = drawn_row(position[1] + line - 1, column, column)
		return cells[1] .. " " .. style(styles[1])
	end
	local filler = "╱ " .. style({ fg = c.pale, bg = c.paper })
	expect("gitsigns diff, deleted line", "  " .. style({ fg = c.ink, bg = c.diff_delete }), drawn(old, 2))
	expect("gitsigns diff, filler for it", filler, drawn(new, 2))
	expect("gitsigns diff, added line", "  " .. style({ fg = c.ink, bg = c.diff_add }), drawn(new, 4))
	expect("gitsigns diff, filler for that", filler, drawn(old, 4))
	vim.api.nvim_win_close(old, true)

	-- what something else has mapped stays, during the diff and after it
	vim.cmd("silent! only | diffoff!")
	vim.cmd("leftabove vnew")
	vim.api.nvim_buf_set_name(0, "gitsigns:///repo/.git//:0:file.txt")
	vim.wo.winhighlight = "Normal:NormalFloat"
	vim.wait(50)
	expect("winhighlight before a diff", "Normal:NormalFloat", vim.wo.winhighlight)
	vim.cmd("windo diffthis")
	vim.wait(50)
	local function mappings()
		return vim.tbl_map(function(win)
			return vim.wo[win].winhighlight
		end, vim.api.nvim_tabpage_list_wins(0))
	end
	expect("winhighlight in a diff", { "Normal:NormalFloat," .. MAPPING, "" }, mappings())
	vim.cmd("diffoff!")
	vim.wait(50)
	expect("winhighlight after a diff", { "Normal:NormalFloat", "" }, mappings())
	-- a diff of two ordinary files
	vim.cmd("wincmd t")
	vim.cmd("bwipeout! | vsplit " .. vim.fn.fnameescape(WORK .. "/sample.ts") .. " | windo diffthis")
	vim.wait(50)
	expect("winhighlight, diff of two files", { "", "" }, mappings())
	vim.cmd("diffoff! | silent! only")
end

------------------------------------------
-- statusline that stays put
------------------------------------------
--- The statusline of the current window as text.
local function statusline_text()
	require("lualine").refresh({ force = true })
	local line = vim.o.statusline
	return vim.api.nvim_eval_statusline(line, { winid = vim.api.nvim_get_current_win(), maxwidth = vim.o.columns }).str
end

local function check_modes()
	vim.cmd("silent! only")
	vim.cmd.edit(WORK .. "/sample.go")
	-- the picker closed last leaves a pending insert behind
	vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "tx", false)
	vim.cmd("edit!")
	-- a key that works in every mode and does not leave it
	local seen
	vim.keymap.set({ "n", "x", "o", "i", "c" }, "<F12>", function()
		seen = { vim.api.nvim_get_mode().mode, statusline_text() }
	end)
	local function expect_mode(what, mode, keys, start)
		seen = nil
		vim.api.nvim_feedkeys(vim.keycode(keys), "mtx", false)
		vim.wait(200, function()
			return seen ~= nil
		end)
		expect("statusline in " .. what, { mode, start }, seen and { seen[1], seen[2]:sub(1, #start) } or "not drawn")
	end
	-- one blank, the mode in seven cells, one blank, then the path after another
	expect_mode("normal mode", "n", "<F12>", " NORMAL   sample.go ")
	expect_mode("insert mode", "i", "i<F12><Esc>", " INSERT   sample.go ")
	expect_mode("visual mode", "v", "v<F12><Esc>", " VISUAL   sample.go ")
	expect_mode("visual line mode", "V", "V<F12><Esc>", " V-LINE   sample.go ")
	expect_mode("visual block mode", "\22", "<C-v><F12><Esc>", " V-BLOCK  sample.go ")
	expect_mode("replace mode", "R", "R<F12><Esc>", " REPLACE  sample.go ")
	expect_mode("command mode", "c", ":<F12><Esc>", " COMMAND  sample.go ")
	expect_mode("operator-pending mode", "no", "d<F12><Esc>", " NORMAL   sample.go ")
	vim.cmd("terminal")
	-- terminal mode starts only once this script is done, so its name is given
	local get_mode = vim.api.nvim_get_mode
	vim.api.nvim_get_mode = function()
		return { mode = "t", blocking = false }
	end
	local text = statusline_text()
	vim.api.nvim_get_mode = get_mode
	expect("statusline in terminal mode", " TERM     terminal ", text:sub(1, #" TERM     terminal "))
	vim.cmd("bwipeout!")
	vim.keymap.del({ "n", "x", "o", "i", "c" }, "<F12>")
end

local function check_position()
	-- a long file with a long line, so that both numbers grow
	vim.cmd("enew!")
	local lines = {}
	for i = 1, 20000 do
		lines[i] = ("x"):rep(i == 12345 and 200 or 1)
	end
	vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
	local location = require("lualine").get_config().sections.lualine_z[1][1]
	for position, expected in pairs({ ["1:1"] = "       1:1  Top ", ["12345:120"] = " 12345:120  61% " }) do
		local row, col = position:match("(%d+):(%d+)")
		vim.api.nvim_win_set_cursor(0, { tonumber(row), tonumber(col) - 1 })
		expect("statusline position " .. position, expected, statusline_text():sub(-#expected))
		expect("statusline position width " .. position, 9, vim.api.nvim_eval_statusline(location, {}).width)
	end
	vim.cmd("bwipeout!")

	local function has_position()
		local text = statusline_text()
		return text:find("%d+:%d+") ~= nil or text:find("%d%d%% $") ~= nil or text:find("%u%l%l $") ~= nil
	end
	local function open(command)
		vim.cmd(command)
		vim.wait(50)
	end
	vim.cmd.edit(WORK .. "/sample.go")
	expect("position in a file", true, has_position())
	open("help")
	expect("position in a help page", true, has_position())
	open("only | enew | setlocal buftype=nofile")
	expect("position in a nofile buffer", false, has_position())
	open("terminal")
	expect("position in a terminal", false, has_position())
	open("bwipeout! | edit " .. vim.fn.fnameescape(WORK .. "/sample.go"))

	-- the panel of a real diff
	local repository = WORK .. "/diff"
	vim.fn.mkdir(repository)
	vim.fn.writefile({ "one" }, repository .. "/changed.txt")
	for _, arguments in ipairs({
		{ "init", "-q" },
		{ "add", "." },
		{ "-c", "user.name=paper", "-c", "user.email=paper@localhost", "commit", "-q", "-m", "one" },
	}) do
		vim.system(vim.list_extend({ "git", "-C", repository }, arguments)):wait()
	end
	vim.fn.writefile({ "two" }, repository .. "/changed.txt")
	vim.cmd("DiffviewOpen -C" .. vim.fn.fnameescape(repository))
	vim.wait(3000, function()
		return vim.bo.filetype == "DiffviewFiles" and #vim.api.nvim_tabpage_list_wins(0) == 3
	end)
	vim.wait(200)
	expect("diff panel", "DiffviewFiles", vim.bo.filetype)
	expect("statusline of the diff panel", " NORMAL   Diff ", statusline_text():match("^ NORMAL%s+%S+ "))
	expect("position in the diff panel", false, has_position())
	local tabline = vim.api.nvim_eval_statusline(vim.o.tabline, { use_tabline = true, maxwidth = 160 }).str
	expect("tab line with a diff", "1 sample.go   2 Diff", vim.trim(tabline))
	vim.cmd("DiffviewClose")
	vim.wait(100)
end

------------------------------------------
-- diagnostics, search, picker, icons
------------------------------------------
local function check_severity_order()
	vim.cmd("silent! only")
	vim.cmd.edit(WORK .. "/sample.go")
	local namespace = vim.api.nvim_create_namespace("paper_diagnostics")
	local ERROR, HINT = vim.diagnostic.severity.ERROR, vim.diagnostic.severity.HINT
	for order, severities in pairs({ ["error first"] = { ERROR, HINT }, ["hint first"] = { HINT, ERROR } }) do
		vim.diagnostic.set(
			namespace,
			0,
			vim.tbl_map(function(severity)
				return { lnum = 0, col = 0, message = "a problem", severity = severity }
			end, severities)
		)
		vim.cmd("normal! gg")
		vim.cmd("redraw!")
		local origin = vim.fn.screenpos(0, 1, 1).row - 1
		local text, styles = drawn_row(origin, 0, 1)
		expect("sign of an error and a hint, " .. order, { "E ", c.red }, { text, styles[1].fg })
		vim.diagnostic.reset(namespace, 0)
	end
end

local function check_diagnostic_message()
	expect("signcolumn", "yes:2", vim.go.signcolumn)
	expect(
		"diagnostics virtual_text",
		{ current_line = true, spacing = 2, prefix = "" },
		vim.diagnostic.config().virtual_text
	)
	vim.cmd("silent! only | enew!")
	expect("signcolumn of a window", "yes:2", vim.wo.signcolumn)
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "line one", "line two", "line three", "line four" })
	local namespace = vim.api.nvim_create_namespace("paper_diagnostics")
	local severity = vim.diagnostic.severity
	local origin = vim.fn.screenpos(0, 1, 1).row - 1
	--- The lines that show a message, with the cursor on `line`.
	local function messages(line)
		vim.api.nvim_win_set_cursor(0, { line, 0 })
		-- headless Neovim does not wait for keys, so these do not come by themselves
		vim.api.nvim_exec_autocmds("CursorMoved", { buf = 0 })
		vim.api.nvim_exec_autocmds("CursorHold", { buf = 0 })
		vim.cmd("redraw!")
		local shown = {}
		for i = 1, 4 do
			if drawn_row(origin + i - 1):find("message " .. i, 1, true) then
				shown[#shown + 1] = i
			end
		end
		return shown
	end
	for level, color in pairs({
		[severity.ERROR] = c.red,
		[severity.WARN] = c.ochre,
		[severity.INFO] = c.blue,
		[severity.HINT] = c.teal,
	}) do
		vim.diagnostic.set(namespace, 0, {
			{ lnum = 1, col = 0, message = "message 2", severity = level },
			{ lnum = 2, col = 0, message = "message 3", severity = level },
		})
		local what = "diagnostic message " .. severity[level]
		expect(what .. ", cursor on a line without one", {}, messages(1))
		expect(what .. ", cursor on the first", { 2 }, messages(2))
		expect_drawn(what, origin + 1, "message 2", { fg = color, bg = c.cursorline })
		expect(what .. ", cursor on the second", { 3 }, messages(3))
		expect(what .. ", cursor on another line", {}, messages(4))
	end

	-- a git mark beside the letter of a diagnostic
	vim.diagnostic.set(namespace, 0, { { lnum = 1, col = 0, message = "a problem", severity = severity.WARN } })
	vim.api.nvim_buf_set_extmark(
		0,
		namespace,
		1,
		0,
		{ sign_text = "┃", sign_hl_group = "GitSignsChange", priority = 6 }
	)
	vim.cmd("redraw!")
	local text, styles = drawn_row(origin + 1, 0, 3)
	expect("signs of a warning on a changed line", { "W ┃ ", c.ochre, c.blue }, { text, styles[1].fg, styles[3].fg })
	vim.diagnostic.reset(namespace, 0)
	vim.cmd("bwipeout!")
end

local function check_search()
	expect("hlsearch", true, vim.o.hlsearch)
	vim.cmd("enew!")
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "match one", "match two", "match three" })
	vim.api.nvim_feedkeys(vim.keycode("gg/match<CR>"), "tx", false)
	vim.cmd("redraw!")
	local function styles_of_matches()
		vim.cmd("redraw!")
		return vim.tbl_map(function(row)
			local position = vim.fn.screenpos(0, row, 1)
			local _, styles = drawn_row(position.row - 1, position.col - 1, position.col - 1)
			return style(styles[1])
		end, { 1, 2, 3 })
	end
	local other = style({ fg = c.ink, bg = c.search })
	-- the search starts after the cursor, so the second match is the current one
	expect("search matches", { other, style({ fg = c.paper, bg = c.ochre }), other }, styles_of_matches())
	vim.api.nvim_feedkeys(vim.keycode("<leader>nh"):gsub("<leader>", vim.g.mapleader), "mtx", false)
	local plain = style({ fg = c.ink, bg = c.paper })
	expect(
		"search matches after <leader>nh",
		{ plain, style({ fg = c.ink, bg = c.cursorline }), plain },
		styles_of_matches()
	)
	vim.cmd("bwipeout!")
end

local function check_picker()
	local directory = WORK .. "/picker/some/directory"
	vim.fn.mkdir(directory, "p")
	vim.fn.writefile({ "text" }, directory .. "/name.txt")
	require("telescope.builtin").find_files({ cwd = WORK .. "/picker" })
	local state = require("telescope.actions.state")
	local picker = state.get_current_picker(vim.api.nvim_get_current_buf())
	vim.wait(2000, function()
		return state.get_selected_entry() ~= nil
	end)
	vim.wait(200)
	local row = vim.api.nvim_buf_get_lines(picker.results_bufnr, 0, 1, false)[1]
	expect("picker row", true, row:find(" name%.txt %.?/?some/directory$") ~= nil or row)
	local border = vim.api.nvim_win_get_buf(picker.preview_border.win_id)
	local title = vim.api.nvim_buf_get_lines(border, 0, 1, false)[1]:gsub("[─┌┐]", "")
	expect("picker preview title", true, vim.trim(title):find("some/directory/name%.txt$") ~= nil or title)

	-- the selected row keeps the colours of the matched letters and of the path
	picker:set_prompt("nam")
	vim.wait(2000, function()
		vim.cmd("redraw!")
		return vim.api.nvim_buf_get_lines(picker.prompt_bufnr, 0, 1, false)[1]:find("nam", 1, true) ~= nil
	end)
	vim.wait(300)
	vim.cmd("redraw!")
	-- the picker is a float, and Neovim does not tell which grid is its own
	local line, width = picker:get_selection_row(), vim.api.nvim_win_get_width(picker.results_win)
	local grid
	for candidate = 2, 200 do
		local ok, text = pcall(drawn_row, line, 0, width - 1, candidate)
		grid = ok and text:find("name.txt some/", 1, true) and candidate or grid
	end
	if grid then
		local bg = c.selection
		expect_drawn("picker, selected row, match", line, "nam", { fg = c.blue, bg = bg, bold = true }, width, grid)
		expect_drawn("picker, selected row, name", line, "e.txt", { fg = c.ink, bg = bg, bold = true }, width, grid)
		expect_drawn("picker, selected row, path", line, "some/", { fg = c.grey, bg = bg, bold = true }, width, grid)
	else
		expect("picker, selected row", "name.txt", "not drawn")
	end
	local icon = require("nvim-web-devicons").get_icon("name.txt", "txt", { default = true })
	expect("picker icon gap", true, row:find(icon .. "  name.txt", 1, true) ~= nil or row)
	require("telescope.actions").close(vim.api.nvim_get_current_buf())
	vim.wait(50)
end

local function check_icon_gaps()
	-- the icon, its own space, then the space between the columns
	local blink = require("blink.cmp.config")
	local draw = blink.completion.menu.draw
	local item = { label = "name", kind = 3, source_id = "lsp", source_name = "LSP" }
	local context = require("blink.cmp.completion.windows.render.context").new(draw, 1, item, {})
	local icon = blink.appearance.kind_icons.Function
	expect("completion icon", icon .. " ", draw.components.kind_icon.text(context))

	-- the name of a file in the picker, and the width that its highlights skip
	local transform = require("telescope.utils").transform_devicons
	local file_icon, file_group = require("nvim-web-devicons").get_icon("a.go", "go")
	expect("picker icon", { file_icon .. "  a.go", file_group, file_icon .. " " }, { transform("a.go", "a.go") })
	expect("picker without icons", { "a.go" }, { transform("a.go", "a.go", true) })

	-- a real popup, read where which-key waits for the next key
	local rows
	vim.cmd.edit(WORK .. "/sample.go")
	local state = require("which-key.state")
	local getchar = state.getchar
	state.getchar = function()
		vim.wait(200)
		for _, win in ipairs(vim.api.nvim_list_wins()) do
			local buf = vim.api.nvim_win_get_buf(win)
			if vim.bo[buf].filetype == "wk" then
				rows = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n")
			end
		end
		return true, vim.keycode("<Esc>")
	end
	require("which-key").show({ keys = "<leader>f" })
	state.getchar = getchar
	expect("which-key popup", true, rows ~= nil and rows:find("Find files in project", 1, true) ~= nil or show(rows))
	-- after the arrow and one space comes the description
	for before in (rows or ""):gmatch("➜([^\n]-)Find ") do
		expect("which-key, between the arrow and the description", " ", before)
	end
end

------------------------------------------
-- tab line
------------------------------------------
local function check_tabline()
	vim.cmd("silent! tabonly | silent! only")
	vim.cmd.edit(WORK .. "/sample.go")
	local function expect_tabline(what, expected, groups)
		local options = { use_tabline = true, maxwidth = 160, highlights = true }
		local drawn = vim.api.nvim_eval_statusline(vim.o.tabline, options)
		expect("tab line, " .. what, expected, (drawn.str:gsub("%s+$", " ")))
		local actual = {}
		for _, part in ipairs(drawn.highlights) do
			local name = part.groups and part.groups[#part.groups] or part.group
			if name ~= actual[#actual] then
				actual[#actual + 1] = name
			end
		end
		expect("tab line groups, " .. what, groups, actual)
	end
	local SEL, TAB, FILL = "TabLineSel", "TabLine", "TabLineFill"
	expect_tabline("one tab", " 1 sample.go ", { SEL, FILL })
	vim.cmd("tabnew")
	expect_tabline("two tabs", " 1 sample.go   2 [No Name] ", { TAB, FILL, SEL, FILL })
	vim.cmd.tabedit(vim.fn.fnameescape(WORK .. "/repository/pkg/lint/100%.txt"))
	expect_tabline("three tabs", " 1 sample.go   2 [No Name]   3 100%.txt ", { TAB, FILL, TAB, FILL, SEL, FILL })
	vim.cmd("tabfirst")
	expect_tabline("first of three", " 1 sample.go   2 [No Name]   3 100%.txt ", { SEL, FILL, TAB, FILL, TAB, FILL })
	-- as drawn, up to the right edge: no X to close a tab
	vim.cmd("redraw!")
	local text = drawn_row(0)
	expect("tab line as drawn", " 1 sample.go   2 [No Name]   3 100%.txt", (text:gsub("%s+$", "")))
	vim.cmd("tabonly")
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
		expect("showmode", false, vim.o.showmode)
		expect("showbreak", "↪ ", vim.o.showbreak)
		expect("fillchars", { eob = " ", diff = "╱" }, vim.opt.fillchars:get())
		expect("catppuccin loaded", false, package.loaded["catppuccin"] ~= nil)
	else
		check_plugin_groups()
		check_palette_module()
		check_no_stray_colours()
		check_text_contrast()
		check_filler_links()
		check_reading_contrast()
		check_statusline_theme()
	end

	if shared then
		-- after the samples, so that groups set by plugins as they load count
		check_samples()
		if full then
			load_every_plugin()
		end
		check_editor_groups()
		check_syntax_groups()
		check_interface_groups()
		check_terminal_colours()
		say(
			("INFO comment grey %s on selection %s: contrast %.2f:1 (AA text is 4.5:1)"):format(
				c.grey,
				c.selection,
				contrast(c.grey, c.selection)
			)
		)
	end
	if full then
		check_file_path()
		check_statusline()
		check_splits()
		check_labels()
		check_diff_colours()
		check_plugin_groups()
		check_borders()
		check_modes()
		check_position()
		check_severity_order()
		check_diagnostic_message()
		check_search()
		check_picker()
		check_icon_gaps()
		check_tabline()
		check_no_stray_colours()
		check_text_contrast()
		check_filler_links()
		check_reading_contrast()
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
