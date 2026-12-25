return {
	"nvim-telescope/telescope.nvim",
	branch = "master",
	cmd = "Telescope",
	keys = {
		{ "<leader>ff", desc = "Find files in project" },
		{ "<leader>fb", desc = "Find files in open buffers" },
		{ "<leader>fg", desc = "Find text in open buffers" },
		{ "<leader>fG", desc = "Find text in project" },
		{ "<leader>fs", desc = "Find LSP symbols in current buffer" },
		{ "<leader>fS", desc = "Find LSP symbols in workspace" },
		{ "<leader>fd", desc = "Find diagnostics in current buffer" },
		{ "<leader>fD", desc = "Find diagnostics in project" },
		{ "<leader>ft", desc = "Find todos" },
	},
	dependencies = {
		"nvim-lua/plenary.nvim",
		{ "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
		"nvim-tree/nvim-web-devicons",
		"folke/todo-comments.nvim",
	},
	config = function()
		local telescope = require("telescope")
		local builtin = require("telescope.builtin")

		-- an icon is drawn two cells wide, so it needs a second space. The icon
		-- is returned with one of them: callers place the highlights after it.
		local utils = require("telescope.utils")
		local transform = utils.transform_devicons
		utils.transform_devicons = function(...)
			local display, hl, icon = transform(...)
			if icon and vim.startswith(display, icon .. " ") then
				return icon .. " " .. display:sub(#icon + 1), hl, icon .. " "
			end
			return display, hl, icon
		end

		telescope.setup({
			defaults = {
				-- a long path is cut on the right, so the name goes first
				path_display = { "filename_first" },
				-- the path of the file as the title of its preview
				dynamic_preview_title = true,
				-- the prompt at the top, the best match right under it
				layout_config = { prompt_position = "top" },
				sorting_strategy = "ascending",
				-- square corners: top, right, bottom, left, then the corners
				borderchars = { "─", "│", "─", "│", "┌", "┐", "┘", "└" },
			},
			pickers = {
				find_files = {
					hidden = true,
					file_ignore_patterns = { "%.git/.*", "node_modules/.*", "%.cache/.*" },
				},
				live_grep = {
					additional_args = { "--hidden" },
					glob_pattern = { "!.git/*", "!node_modules/*", "!.cache/*" },
				},
			},
		})

		local fzf_ok, _ = pcall(telescope.load_extension, "fzf")
		if not fzf_ok then
			vim.notify("Telescope fzf extension failed to load", vim.log.levels.WARN)
		end

		local project_root = function()
			local root_names = { ".git", "go.mod", "Makefile" }

			-- get path to current buffer, fall back to cwd if unnamed buffer
			local fname = vim.api.nvim_buf_get_name(0)
			local cwd
			if fname == "" then
				cwd = vim.fn.getcwd()
			else
				cwd = vim.fs.dirname(fname)
			end

			-- searching upward for root directory
			local root_file = vim.fs.find(root_names, { path = cwd, upward = true })[1]
			-- if root_names not found, return cwd
			if root_file == nil then
				return cwd
			end

			return vim.fs.dirname(root_file)
		end

		local find_file_in_project = function()
			builtin.find_files({ cwd = project_root() })
		end

		local find_text_in_project = function()
			builtin.live_grep({ cwd = project_root() })
		end

		local find_text_in_open_buffers = function()
			builtin.live_grep({ grep_open_files = true })
		end

		local find_diagnostics_in_current_buffer = function()
			builtin.diagnostics({ bufnr = 0 })
		end

		-- set keymaps
		-- find files
		vim.keymap.set("n", "<leader>ff", find_file_in_project, { desc = "Find files in project" })
		vim.keymap.set("n", "<leader>fb", builtin.buffers, { desc = "Find files in open buffers" })
		-- find text
		vim.keymap.set("n", "<leader>fg", find_text_in_open_buffers, { desc = "Find text in open buffers" })
		vim.keymap.set("n", "<leader>fG", find_text_in_project, { desc = "Find text in project" })
		-- find lsp symbols
		vim.keymap.set("n", "<leader>fs", builtin.lsp_document_symbols, { desc = "Find LSP symbols in current buffer" })
		vim.keymap.set("n", "<leader>fS", builtin.lsp_dynamic_workspace_symbols, { desc = "Find LSP symbols in workspace" })
		-- find diagnostics
		vim.keymap.set("n", "<leader>fd", find_diagnostics_in_current_buffer, { desc = "Find diagnostics in current buffer" })
		vim.keymap.set("n", "<leader>fD", builtin.diagnostics, { desc = "Find diagnostics in project" })
		-- find TODOs
		vim.keymap.set("n", "<leader>ft", "<cmd>TodoTelescope<cr>", { desc = "Find todos" })
	end,
}
