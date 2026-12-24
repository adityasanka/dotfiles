-- Loaded by verify_nvim.sh before the config. Everything in the config that
-- downloads or launches an external tool is replaced by a stub, so that a run
-- needs no network and gives the same result on every machine. The rest of the
-- config runs as it is.

local function noop() end

local function stub(name, module)
	package.preload[name] = function()
		return module
	end
end

-- fetches every plugin's repository
stub("lazy.manage.checker", {
	running = false,
	updated = {},
	reported = {},
	start = noop,
	check = noop,
	fast_check = noop,
	report = noop,
})
-- install and update language servers and tools
stub("mason-tool-installer", { setup = noop, run_on_start = noop, check_install = noop, clean = noop })
stub("mason-lspconfig", { setup = noop })
-- downloads and compiles parsers
stub("nvim-treesitter.install", { install = noop, update = noop, uninstall = noop })
-- runs linters on the open file
stub("lint", { linters = {}, linters_by_ft = {}, try_lint = noop })

-- in case something new slips past the stubs, it fails instead of downloading
vim.env.GIT_ALLOW_PROTOCOL = "file"
for _, name in ipairs({ "http_proxy", "https_proxy", "all_proxy" }) do
	vim.env[name] = "http://127.0.0.1:9"
	vim.env[name:upper()] = "http://127.0.0.1:9"
end
