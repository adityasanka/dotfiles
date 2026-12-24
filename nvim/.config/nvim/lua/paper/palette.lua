-- The Paper palette: the only place in this config that spells out a colour.
-- It mirrors paper/palette.json in the dotfiles repo, which cannot be read once
-- this package is stowed. paper/verify_nvim.sh fails if the two differ.

return {
	name = "Paper",
	background = "#F6F6F3",
	foreground = "#222222",
	selection = "#C9D9F5",
	cursorline = "#ECECE8",
	-- ANSI 0 to 15 (so ansi[1] is ANSI 0)
	-- stylua: ignore
	ansi = {
		"#222222", "#AE3312", "#006C4C", "#7E5800",
		"#2759BC", "#8A4192", "#056872", "#C6C6C0",
		"#6A6A66", "#B81B00", "#006C44", "#8A5100",
		"#1654CF", "#9330A3", "#006877", "#FFFFFF",
	},
	-- ANSI number of each named colour
	-- stylua: ignore
	names = {
		ink = 0, red = 1, green = 2, ochre = 3,
		blue = 4, purple = 5, teal = 6, pale = 7, grey = 8,
	},
	surfaces = {
		diff_add = "#D8E5DF",
		diff_change = "#DDE3EC",
		diff_delete = "#EDDFD8",
		diff_text = "#BCCAE4",
		search = "#DED6C2",
		ghost = "#8C8C87",
	},
}
