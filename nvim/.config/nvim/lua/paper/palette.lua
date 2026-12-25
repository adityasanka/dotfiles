-- The Paper palette: the only place in this config that spells out a colour.
-- It mirrors paper/palette.json in the dotfiles repo, which cannot be read once
-- this package is stowed. paper/verify_nvim.sh fails if the two differ.

return {
	name = "Paper",
	background = "#F6F6F3",
	foreground = "#222222",
	selection = "#CBDBF6",
	cursorline = "#ECECE8",
	-- ANSI 0 to 15 (so ansi[1] is ANSI 0)
	-- stylua: ignore
	ansi = {
		"#222222", "#8A1A0A", "#006C4C", "#7E5800",
		"#2759BC", "#8A4192", "#005770", "#70706B",
		"#5C5C58", "#B81B00", "#006C44", "#775200",
		"#1654CF", "#9330A3", "#005674", "#FFFFFF",
	},
	-- ANSI number of each named colour
	-- stylua: ignore
	names = {
		ink = 0, red = 1, green = 2, ochre = 3,
		blue = 4, purple = 5, teal = 6, grey = 8,
	},
	surfaces = {
		diff_add = "#D9F0E5",
		diff_change = "#DDE3EC",
		diff_delete = "#EDD9CF",
		diff_text = "#C6DAFF",
		search = "#DED6C2",
		ghost = "#8C8C87",
		pale = "#C6C6C0",
		tint = "#E6E6E1",
		float = "#FFFFFF",
	},
}
