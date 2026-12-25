-- Highlight groups of the plugins in this config. Plugins define their groups
-- with `default = true`, so what is set here wins.

local M = {}

-- Symbol kinds, in the colour the symbol has in code. Used by the completion
-- menu, the outline and Trouble.
local KINDS = {
	blue = { "Function", "Method", "Constructor", "Folder" },
	teal = { "Class", "Enum", "Interface", "Module", "Namespace", "Package", "Struct", "TypeParameter" },
	ochre = { "Boolean", "Color", "Constant", "EnumMember", "Null", "Number", "Unit", "Value" },
	purple = { "Event", "Keyword", "Operator" },
	green = { "Snippet", "String" },
	ink = { "Array", "Field", "File", "Key", "Object", "Property", "Reference", "Text", "Variable" },
}

---@param c table<string, string> colours by role, see paper.colors()
---@return table<string, vim.api.keyset.highlight>
function M.get(c)
	local ink = { fg = c.ink }
	local grey = { fg = c.grey }
	local panel = { fg = c.ink, bg = c.paper }
	local float = { fg = c.ink, bg = c.float }
	local border = { fg = c.pale, bg = c.float }
	local title = { fg = c.ink, bg = c.float, bold = true }
	-- the selected row of a menu: no text colour, so that matched letters and
	-- dim parts keep theirs; and a line that is only marked
	local selected = { bg = c.selection, bold = true }
	local marked = { bg = c.selection }
	local match = { fg = c.blue, bold = true }

	local groups = {
		------------------------------------------
		-- telescope (picker)
		------------------------------------------
		TelescopeNormal = float,
		TelescopeBorder = border,
		TelescopeTitle = title,
		TelescopeSelection = selected,
		TelescopeSelectionCaret = { fg = c.blue, bg = c.selection, bold = true },
		TelescopeMultiSelection = { fg = c.purple },
		TelescopeMultiIcon = { fg = c.purple },
		TelescopeMatching = match,
		TelescopePromptPrefix = match,
		TelescopePromptCounter = grey,
		TelescopePreviewLine = marked,
		TelescopePreviewMatch = { fg = c.ink, bg = c.search },
		TelescopeResultsLineNr = grey,
		TelescopeResultsComment = grey,
		-- the letters of git status; by default the tints of a diff
		TelescopeResultsDiffDelete = { fg = c.red },

		------------------------------------------
		-- blink.cmp (completion)
		------------------------------------------
		BlinkCmpMenu = float,
		BlinkCmpMenuBorder = border,
		BlinkCmpMenuSelection = selected,
		BlinkCmpLabel = ink,
		BlinkCmpLabelMatch = match,
		BlinkCmpLabelDeprecated = { fg = c.grey, strikethrough = true },
		BlinkCmpLabelDetail = grey,
		BlinkCmpLabelDescription = grey,
		BlinkCmpSource = grey,
		BlinkCmpKind = ink,
		BlinkCmpGhostText = { fg = c.ghost },
		BlinkCmpDoc = float,
		BlinkCmpDocBorder = border,
		BlinkCmpDocSeparator = border,
		BlinkCmpDocCursorLine = marked,
		BlinkCmpSignatureHelp = float,
		BlinkCmpSignatureHelpBorder = border,
		BlinkCmpSignatureHelpActiveParameter = match,
		BlinkCmpScrollBarThumb = { bg = c.pale },
		BlinkCmpScrollBarGutter = { bg = c.cursorline },

		------------------------------------------
		-- Trouble (diagnostics list)
		------------------------------------------
		TroubleNormal = panel,
		TroubleNormalNC = panel,
		TroubleText = ink,
		TroublePreview = marked,
		TroubleFilename = { fg = c.ink, bold = true },
		TroubleBasename = { fg = c.ink, bold = true },
		TroubleDirectory = grey,
		TroubleIconDirectory = { fg = c.blue },
		TroubleSource = grey,
		TroubleCode = grey,
		TroublePos = grey,
		TroubleCount = grey,
		TroubleIndent = grey,
		TroubleIndentFoldClosed = { fg = c.ink, bold = true },

		------------------------------------------
		-- Oil (file explorer)
		------------------------------------------
		OilDir = { fg = c.blue, bold = true },
		OilDirIcon = { fg = c.blue },
		OilFile = ink,
		OilHidden = grey,
		OilDirHidden = grey,
		OilFileHidden = grey,
		OilEmpty = grey,
		OilSocket = { fg = c.purple },
		OilLink = { fg = c.teal },
		OilLinkTarget = grey,
		OilOrphanLink = { fg = c.red },
		OilOrphanLinkTarget = { fg = c.red },
		OilCreate = { fg = c.green },
		OilDelete = { fg = c.red },
		OilMove = { fg = c.ochre },
		OilCopy = { fg = c.teal },
		OilChange = { fg = c.blue },

		------------------------------------------
		-- Diffview
		------------------------------------------
		DiffviewFilePanelTitle = { fg = c.ink, bold = true },
		DiffviewFilePanelRootPath = grey,
		DiffviewFilePanelCounter = grey,
		DiffviewFilePanelFileName = ink,
		DiffviewFilePanelSelected = { fg = c.ink, bold = true },
		DiffviewFilePanelPath = grey,
		DiffviewFilePanelInsertions = { fg = c.green },
		DiffviewFilePanelDeletions = { fg = c.red },
		DiffviewFilePanelConflicts = { fg = c.ochre },
		DiffviewFolderName = { fg = c.blue },
		DiffviewFolderSign = { fg = c.blue },
		DiffviewHash = { fg = c.ochre },
		DiffviewReference = { fg = c.blue },
		DiffviewReflogSelector = { fg = c.purple },
		DiffviewPrimary = { fg = c.blue },
		DiffviewSecondary = { fg = c.green },
		DiffviewDim1 = grey,
		DiffviewStatusAdded = { fg = c.green },
		DiffviewStatusUntracked = { fg = c.green },
		DiffviewStatusModified = { fg = c.blue },
		DiffviewStatusRenamed = { fg = c.blue },
		DiffviewStatusCopied = { fg = c.blue },
		DiffviewStatusTypeChange = { fg = c.blue },
		DiffviewStatusUnmerged = { fg = c.ochre },
		DiffviewStatusUnknown = { fg = c.red },
		DiffviewStatusDeleted = { fg = c.red },
		DiffviewStatusBroken = { fg = c.red },
		DiffviewStatusIgnored = grey,
		DiffviewDiffAdd = { bg = c.diff_add },
		DiffviewDiffChange = { bg = c.diff_change },
		DiffviewDiffText = { bg = c.diff_text },
		-- deleted code on the left keeps its syntax colours
		DiffviewDiffAddAsDelete = { bg = c.diff_delete },
		-- filler lines
		DiffviewDiffDelete = { fg = c.pale },
		DiffviewDiffDeleteDim = { fg = c.pale },

		------------------------------------------
		-- which-key
		------------------------------------------
		WhichKey = match,
		WhichKeyNormal = float,
		WhichKeyBorder = border,
		WhichKeyTitle = title,
		WhichKeyGroup = { fg = c.purple },
		WhichKeyDesc = ink,
		WhichKeySeparator = grey,
		WhichKeyValue = grey,
		WhichKeyIcon = { fg = c.blue },
		WhichKeyIconAzure = { fg = c.blue },
		WhichKeyIconBlue = { fg = c.blue },
		WhichKeyIconCyan = { fg = c.teal },
		WhichKeyIconGreen = { fg = c.green },
		WhichKeyIconGrey = grey,
		WhichKeyIconOrange = { fg = c.ochre },
		WhichKeyIconPurple = { fg = c.purple },
		WhichKeyIconRed = { fg = c.red },
		WhichKeyIconYellow = { fg = c.ochre },

		------------------------------------------
		-- alpha (dashboard), names given in start-screen.lua
		------------------------------------------
		AlphaHeader = ink,
		AlphaButtons = ink,
		AlphaShortcut = match,
		AlphaFooter = grey,

		------------------------------------------
		-- aerial (symbols outline)
		------------------------------------------
		AerialNormal = ink,
		AerialNormalFloat = float,
		AerialLine = marked,
		AerialLineNC = marked,
		AerialGuide = grey,
		AerialPrivate = grey,
		AerialProtected = grey,

		------------------------------------------
		-- gitsigns
		------------------------------------------
		GitSignsCurrentLineBlame = { fg = c.ghost },
		GitSignsAddPreview = { bg = c.diff_add },
		GitSignsDeletePreview = { bg = c.diff_delete },
		GitSignsDeleteVirtLn = { bg = c.diff_delete },
		GitSignsAddInline = { bg = c.diff_text },
		GitSignsChangeInline = { bg = c.diff_text },
		GitSignsDeleteInline = { bg = c.diff_text },

		------------------------------------------
		-- zen-mode, mason, lazy
		------------------------------------------
		ZenBg = { fg = c.paper, bg = c.paper },
		LazyNormal = float,
		MasonNormal = float,
		LazyBackdrop = { bg = c.ink },
		MasonBackdrop = { bg = c.ink },
		MasonHeader = { fg = c.paper, bg = c.ink, bold = true },
		MasonHeaderSecondary = { fg = c.paper, bg = c.blue, bold = true },
		MasonHighlight = { fg = c.blue },
		MasonHighlightBlock = { fg = c.paper, bg = c.blue },
		MasonHighlightBlockBold = { fg = c.paper, bg = c.blue, bold = true },
		MasonHighlightSecondary = { fg = c.ochre },
		MasonHighlightBlockSecondary = { fg = c.paper, bg = c.ochre },
		MasonHighlightBlockBoldSecondary = { fg = c.paper, bg = c.ochre, bold = true },
		MasonMuted = grey,
		MasonMutedBlock = { fg = c.ink, bg = c.cursorline },
		MasonMutedBlockBold = { fg = c.ink, bg = c.cursorline, bold = true },
	}

	for color, kinds in pairs(KINDS) do
		for _, kind in ipairs(kinds) do
			groups["BlinkCmpKind" .. kind] = { fg = c[color] }
			groups["Aerial" .. kind .. "Icon"] = { fg = c[color] }
			groups["TroubleIcon" .. kind] = { fg = c[color] }
		end
	end

	-- Staged hunks are done with, so their signs are plain grey. gitsigns would
	-- mix a lighter shade of each colour, which is not in the palette.
	for sign, color in pairs({
		Add = c.green,
		Untracked = c.green,
		Change = c.blue,
		Changedelete = c.blue,
		Delete = c.red,
		Topdelete = c.red,
	}) do
		for _, part in ipairs({ "", "Nr", "Cul" }) do
			groups["GitSigns" .. sign .. part] = { fg = color }
			groups["GitSignsStaged" .. sign .. part] = { fg = c.ghost }
		end
	end

	-- todo-comments: Bg is the keyword, Fg the text after it
	for keyword, color in pairs({
		FIX = c.red,
		TODO = c.blue,
		HACK = c.ochre,
		WARN = c.ochre,
		PERF = c.purple,
		TEST = c.purple,
		NOTE = c.teal,
	}) do
		-- reversed, so that it stays readable on the tint of a diff line
		groups["TodoBg" .. keyword] = { fg = color, bold = true, reverse = true }
		groups["TodoFg" .. keyword] = { fg = color }
		groups["TodoSign" .. keyword] = { fg = color }
	end

	return groups
end

return M
