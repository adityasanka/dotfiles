return {
	"folke/which-key.nvim",
	event = "VeryLazy",
	opts = {
		win = {
			-- spans the screen, so a rule on top is enough to set it apart:
			-- top left, top, top right, right, then nothing below, left
			border = { "─", "─", "─", " ", "", "", "", " " },
		},
		-- no icon in front of a description: it is two cells wide and would touch
		-- the text
		icons = { mappings = false },
		spec = {
			-- Hide utility key bindings for a cleaner menu
			{ "<leader>+", hidden = true, desc = "Increment number" },
			{ "<leader>-", hidden = true, desc = "Decrement number" },
			{ "<leader>.", hidden = true, desc = "Go to definition" },
			{ "<leader>,", hidden = true, desc = "Jump back" },
			-- Named groups
			{ "<leader>c", group = "Code" },
			{ "<leader>f", group = "Find" },
			{ "<leader>g", group = "Git" },
			{ "<leader>n", group = "Clear" },
			{ "<leader>s", group = "Split" },
			{ "<leader>t", group = "Toggle" },
			{ "<leader>w", group = "Session" },
			{ "<leader>x", group = "Diagnostics" },
		},
	},
}
