local M = {}

---@param c table<string, string> colours by role, see paper.colors()
---@return table<string, vim.api.keyset.highlight>
function M.get(c)
	local bar = { fg = c.ink, bg = c.tint }
	local quiet_bar = { fg = c.grey, bg = c.tint }
	local float = { fg = c.ink, bg = c.float }
	local float_border = { fg = c.pale, bg = c.float }
	local selected = { fg = c.ink, bg = c.selection, bold = true }
	local definition = { fg = c.blue, bold = true }
	local current_match = { fg = c.paper, bg = c.ochre }

	local groups = {
		------------------------------------------
		-- editor
		------------------------------------------
		Normal = { fg = c.ink, bg = c.paper },
		NormalNC = { link = "Normal" },
		Cursor = { fg = c.paper, bg = c.ink },
		lCursor = { link = "Cursor" },
		CursorIM = { link = "Cursor" },
		TermCursor = { link = "Cursor" },
		MCursor = { link = "Cursor" },
		MCursorVisual = { link = "Visual" },
		CursorLine = { bg = c.cursorline },
		CursorColumn = { link = "CursorLine" },
		ColorColumn = { bg = c.cursorline },
		LineNr = { fg = c.grey },
		CursorLineNr = { fg = c.ink, bold = true },
		SignColumn = { fg = c.grey, bg = c.paper },
		FoldColumn = { fg = c.grey, bg = c.paper },
		Folded = { fg = c.grey, bg = c.cursorline },
		WinSeparator = { fg = c.pale },
		VertSplit = { link = "WinSeparator" },
		-- blank through fillchars; this covers a window that sets its own
		EndOfBuffer = { fg = c.paper },
		-- not pale: Ghostty would lift that to black, see its minimum-contrast
		NonText = { fg = c.ghost },
		Whitespace = { fg = c.ghost },
		SpecialKey = { fg = c.ghost },
		Conceal = { fg = c.grey },
		Dimmed = { fg = c.ghost },

		-- no foreground: selected text keeps its own colour
		Visual = { bg = c.selection },
		VisualNOS = { link = "Visual" },
		Search = { fg = c.ink, bg = c.search },
		CurSearch = current_match,
		IncSearch = current_match,
		Substitute = current_match,
		MatchParen = { bold = true, underline = true },
		QuickFixLine = { bg = c.selection },
		SnippetTabstop = { bg = c.selection },

		StatusLine = bar,
		StatusLineNC = quiet_bar,
		StatusLineRemote = bar,
		StatusLineTerm = { link = "StatusLine" },
		StatusLineTermNC = { link = "StatusLineNC" },
		-- parts of the file path, used in status-line.lua
		StatusLineDirectory = quiet_bar,
		StatusLineFile = { fg = c.ink, bg = c.tint, bold = true },
		StatusLineModified = { fg = c.ochre, bg = c.tint, bold = true },
		TabLine = quiet_bar,
		TabLineFill = quiet_bar,
		TabLineSel = { fg = c.blue, bg = c.tint, bold = true },
		WinBar = { fg = c.ink, bg = c.paper, bold = true },
		WinBarNC = { fg = c.grey, bg = c.paper },

		Title = { fg = c.ink, bold = true },
		Directory = { fg = c.blue },
		ErrorMsg = { fg = c.red },
		StderrMsg = { fg = c.red },
		WarningMsg = { fg = c.ochre },
		OkMsg = { fg = c.green },
		MoreMsg = { fg = c.blue },
		Question = { fg = c.blue },
		ModeMsg = { fg = c.ink, bold = true },
		MsgSeparator = { fg = c.ink },

		SpellBad = { sp = c.red, undercurl = true },
		SpellCap = { sp = c.ochre, undercurl = true },
		SpellLocal = { sp = c.teal, undercurl = true },
		SpellRare = { sp = c.purple, undercurl = true },

		------------------------------------------
		-- popup menu and floats
		------------------------------------------
		Pmenu = float,
		PmenuSel = selected,
		PmenuKind = { fg = c.teal },
		PmenuKindSel = selected,
		PmenuExtra = { fg = c.grey },
		PmenuExtraSel = selected,
		PmenuMatch = { fg = c.blue, bold = true },
		PmenuMatchSel = { fg = c.blue, bold = true },
		PmenuSbar = { bg = c.cursorline },
		PmenuThumb = { bg = c.pale },
		PmenuBorder = float_border,
		PmenuShadow = { bg = c.ink, blend = 80 },
		PmenuShadowThrough = { bg = c.ink, blend = 100 },
		WildMenu = { link = "PmenuSel" },
		ComplMatchIns = {},
		ComplHint = { fg = c.ghost },
		ComplHintMore = { fg = c.ghost },
		PreInsert = { fg = c.ghost },
		NormalFloat = float,
		FloatBorder = float_border,
		FloatTitle = { fg = c.ink, bg = c.float, bold = true },
		FloatFooter = { fg = c.grey, bg = c.float },
		FloatShadow = { bg = c.ink, blend = 80 },
		FloatShadowThrough = { bg = c.ink, blend = 100 },

		------------------------------------------
		-- diff
		------------------------------------------
		DiffAdd = { bg = c.diff_add },
		DiffChange = { bg = c.diff_change },
		-- only filler lines: no code is on them, so they are not red
		DiffDelete = { fg = c.pale },
		DiffText = { bg = c.diff_text },
		DiffTextAdd = { link = "DiffText" },
		Added = { fg = c.green },
		Changed = { fg = c.blue },
		Removed = { fg = c.red },
		-- a patch or a commit shown with syntax highlighting
		diffAdded = { link = "Added" },
		diffChanged = { link = "Changed" },
		diffRemoved = { link = "Removed" },

		------------------------------------------
		-- LSP interface
		------------------------------------------
		LspReferenceText = { bg = c.diff_change },
		LspReferenceRead = { link = "LspReferenceText" },
		LspReferenceWrite = { link = "LspReferenceText" },
		LspReferenceTarget = { link = "LspReferenceText" },
		LspSignatureActiveParameter = { fg = c.blue, bold = true },
		LspInlayHint = { fg = c.ghost },
		LspCodeLens = { fg = c.ghost },
		LspCodeLensSeparator = { fg = c.ghost },

		------------------------------------------
		-- legacy syntax
		------------------------------------------
		Comment = { fg = c.grey },
		SpecialComment = { fg = c.grey },
		Delimiter = { fg = c.grey },
		Constant = { fg = c.ochre },
		Number = { fg = c.ochre },
		Float = { fg = c.ochre },
		Boolean = { fg = c.ochre },
		String = { fg = c.green },
		Character = { fg = c.green },
		Special = { fg = c.red },
		SpecialChar = { fg = c.red },
		Identifier = { fg = c.ink },
		Function = { fg = c.blue },
		Operator = { fg = c.ink },
		Statement = { fg = c.purple },
		Conditional = { fg = c.purple },
		Repeat = { fg = c.purple },
		Label = { fg = c.purple },
		Keyword = { fg = c.purple },
		Exception = { fg = c.purple },
		PreProc = { fg = c.purple },
		Include = { fg = c.purple },
		Define = { fg = c.purple },
		PreCondit = { fg = c.purple },
		StorageClass = { fg = c.purple },
		Structure = { fg = c.purple },
		Typedef = { fg = c.purple },
		Macro = { fg = c.blue },
		Type = { fg = c.teal },
		Tag = { fg = c.purple },
		Debug = { fg = c.red },
		Underlined = { fg = c.blue, underline = true },
		Error = { fg = c.red },
		Todo = { fg = c.ochre, bold = true },

		------------------------------------------
		-- Treesitter
		-- a capture without an entry falls back to its parent:
		-- @keyword.return is @keyword
		------------------------------------------
		["@variable"] = { fg = c.ink },
		["@variable.builtin"] = { fg = c.purple },
		["@variable.parameter"] = { fg = c.ink },
		["@variable.parameter.builtin"] = { fg = c.ink },
		["@variable.member"] = { fg = c.ink },
		["@property"] = { fg = c.ink },
		["@module"] = { fg = c.ink },
		["@module.builtin"] = { fg = c.ink },
		["@label"] = { fg = c.purple },

		["@constant"] = { fg = c.ochre },
		["@constant.builtin"] = { fg = c.ochre },
		["@constant.macro"] = { fg = c.ochre },
		["@boolean"] = { fg = c.ochre },
		["@number"] = { fg = c.ochre },
		["@number.float"] = { fg = c.ochre },
		["@string"] = { fg = c.green },
		["@string.regexp"] = { fg = c.green },
		["@string.special"] = { fg = c.green },
		["@string.special.url"] = { fg = c.blue },
		["@string.escape"] = { fg = c.red },
		["@character"] = { fg = c.green },
		["@character.special"] = { fg = c.red },

		-- @function and @function.method are definitions and stand out; a call
		-- is plain text
		["@function"] = definition,
		["@function.method"] = definition,
		["@function.call"] = { fg = c.ink },
		["@function.method.call"] = { fg = c.ink },
		["@function.builtin"] = { fg = c.ink },
		["@function.macro"] = { fg = c.blue },
		["@constructor"] = { fg = c.teal },
		-- the Go query captures calls to newX() and makeX()
		["@constructor.go"] = { fg = c.ink },
		-- the Lua query captures the braces of a table
		["@constructor.lua"] = { fg = c.grey },

		["@type"] = { fg = c.teal },
		["@type.builtin"] = { fg = c.teal },
		["@type.definition"] = { fg = c.teal },
		["@attribute"] = { fg = c.purple },
		["@attribute.builtin"] = { fg = c.purple },
		["@keyword"] = { fg = c.purple },
		["@operator"] = { fg = c.ink },
		["@punctuation"] = { fg = c.grey },
		["@punctuation.special"] = { fg = c.grey },
		["@comment"] = { fg = c.grey },
		["@comment.error"] = { fg = c.red, bold = true },
		["@comment.warning"] = { fg = c.ochre, bold = true },
		["@comment.todo"] = { fg = c.ochre, bold = true },
		["@comment.note"] = { fg = c.blue, bold = true },
		["@tag"] = { fg = c.purple },
		["@tag.builtin"] = { fg = c.purple },
		["@tag.attribute"] = { fg = c.ink },
		["@tag.delimiter"] = { fg = c.grey },

		["@markup.heading"] = { fg = c.ink, bold = true },
		["@markup.heading.1"] = { fg = c.blue, bold = true },
		["@markup.strong"] = { bold = true },
		["@markup.italic"] = { italic = true },
		["@markup.strikethrough"] = { strikethrough = true },
		["@markup.underline"] = { underline = true },
		["@markup.link"] = { fg = c.grey },
		["@markup.link.label"] = { fg = c.blue },
		["@markup.link.url"] = { fg = c.blue },
		-- help pages: a link is a tag to jump to, not punctuation
		["@markup.link.vimdoc"] = { fg = c.blue, underline = true },
		["@markup.raw"] = { fg = c.green },
		-- front matter fences, and the language name on a code fence
		["@keyword.directive.markdown"] = { fg = c.grey },
		["@label.markdown"] = { fg = c.grey },
		["@markup.list"] = { fg = c.grey },
		["@markup.quote"] = { fg = c.grey },

		------------------------------------------
		-- LSP semantic tokens
		-- drawn over Treesitter, which already tells a call from a definition
		------------------------------------------
		["@lsp.type.macro"] = { fg = c.blue },
		["@lsp.type.type"] = { fg = c.teal },
		["@lsp.type.class"] = { fg = c.teal },
		["@lsp.type.struct"] = { fg = c.teal },
		["@lsp.type.interface"] = { fg = c.teal },
		["@lsp.type.enum"] = { fg = c.teal },
		["@lsp.type.typeParameter"] = { fg = c.teal },
		["@lsp.type.enumMember"] = { fg = c.ochre },
		["@lsp.type.decorator"] = { fg = c.purple },
		-- gopls has no constant token: a constant is a read-only variable. Go
		-- only, because in TypeScript every `const` binding is read-only too
		["@lsp.typemod.variable.readonly.go"] = { fg = c.ochre },
	}

	-- gopls marks a definition with "definition", other servers "declaration"
	for _, kind in ipairs({ "function", "method" }) do
		for _, modifier in ipairs({ "definition", "declaration" }) do
			groups[("@lsp.typemod.%s.%s"):format(kind, modifier)] = definition
		end
	end

	-- Tokens that know less than Treesitter does: a string token would paint
	-- over the escapes in it, a variable token over constants, a function token
	-- over the difference between a call and a definition. Left empty so that the
	-- Treesitter colour shows.
	-- stylua: ignore
	for _, kind in ipairs({
		"variable", "parameter", "property", "event", "namespace", "comment",
		"string", "number", "regexp", "keyword", "modifier", "operator",
		"function", "method",
	}) do
		groups["@lsp.type." .. kind] = {}
	end

	-- keys in data files are blue, so that they stand apart from the values
	for _, lang in ipairs({ "json", "yaml", "toml" }) do
		groups["@property." .. lang] = { fg = c.blue }
	end

	------------------------------------------
	-- diagnostics
	------------------------------------------
	for severity, color in pairs({
		Error = c.red,
		Warn = c.ochre,
		Info = c.blue,
		Hint = c.teal,
		Ok = c.green,
	}) do
		groups["Diagnostic" .. severity] = { fg = color }
		groups["DiagnosticUnderline" .. severity] = { sp = color, undercurl = true }
	end
	groups.DiagnosticDeprecated = { sp = c.red, strikethrough = true }
	groups.DiagnosticUnnecessary = { fg = c.grey }

	return groups
end

return M
