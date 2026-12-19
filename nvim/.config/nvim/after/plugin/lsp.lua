require("mason").setup({})
require("mason-lspconfig").setup({
	ensure_installed = { "pyright", "zls", "lua_ls", "clangd" },
	automatic_installation = true,
	automatic_enable = true,
})

local capabilities = require("blink.cmp").get_lsp_capabilities()

--
-- Clangd
--
vim.lsp.config("clangd", {
	capabilities = vim.tbl_deep_extend("force", {}, capabilities, {}),
	cmd = { "clangd", "--background-index", "--clang-tidy" },
	filetypes = { "c", "cpp" },
	init_options = {
		fallbackFlags = { "-std=c11" },
	},
})

--
-- Lua
--
vim.lsp.config("lua_ls", {
	capabilities = vim.tbl_deep_extend("force", {}, capabilities, {}),
	cmd = { "lua-language-server" },
	filetypes = { "lua" },
	root_markers = { ".luarc.json", ".luarc.jsonc", ".git" },
	settings = {
		Lua = {
			runtime = { version = "LuaJIT" },
			diagnostics = { globals = { "vim" } },
			workspace = {
				library = vim.api.nvim_get_runtime_file("", true),
				checkThirdParty = false,
			},
			telemetry = { enable = false },
		},
	},
})

--
-- RUST
--
vim.lsp.config("rust_analyzer", {
	capabilities = vim.tbl_deep_extend("force", {}, capabilities, {}),
	-- Use the nightly toolchain's rust-analyzer (rustup default is nightly).
	-- The rust stdlib source's own `library/Cargo.toml` uses the nightly-only
	-- `profile-rustflags` cargo feature; stable cargo refuses to parse it
	-- ("failed to run build scripts"). Running the nightly toolchain end-to-end
	-- means RA's cargo subprocesses parse the sysroot manifest correctly.
	cmd = { "rustup", "run", "nightly", "rust-analyzer" },
	filetypes = { "rust" },
	root_markers = { "Cargo.toml", ".git" },
	single_file_support = false,
	settings = {
		["rust-analyzer"] = {
			-- Build into target/rust-analyzer instead of target/, so RA's
			-- `cargo check` doesn't fight a terminal `cargo build` for the
			-- target-dir lock or invalidate each other's build cache.
			cargo = { targetDir = true },
			check = { workspace = false },
			diagnostics = {
				enable = true,
			},
		},
	},
	before_init = function(init_params, config)
		-- See https://github.com/rust-lang/rust-analyzer/blob/eb5da56d839ae0a9e9f50774fa3eb78eb0964550/docs/dev/lsp-extensions.md?plain=1#L26
		if config.settings and config.settings["rust-analyzer"] then
			init_params.initializationOptions = config.settings["rust-analyzer"]
		end
	end,
})
-- rust_analyzer is no longer a mason package, so mason-lspconfig's
-- automatic_enable won't start it. Enable it explicitly.
vim.lsp.enable("rust_analyzer")

--
-- ZIG
--
vim.lsp.config("zls", {
	capabilities = vim.tbl_deep_extend("force", {}, capabilities, {}),
	cmd = { "zls" },
	filetypes = { "zig", "zir" },
	root_markers = { "build.zig", ".git" },
	settings = {
		zls = {
			semantic_tokens = "partial",
			warn_style = true,
		},
	},
})

--
-- ODIN
--
-- ols is built from source in ~/ols (not a mason package), so enable it
-- explicitly. Per-project settings go in an ols.json at the project root;
-- the init_options below are the defaults when a project has none.
vim.lsp.config("ols", {
	capabilities = vim.tbl_deep_extend("force", {}, capabilities, {}),
	cmd = { vim.env.HOME .. "/ols/ols" },
	filetypes = { "odin" },
	root_markers = { "ols.json", ".git" },
	init_options = {
		checker_args = "-strict-style",
		enable_semantic_tokens = true,
		enable_document_symbols = true,
		enable_hover = true,
		enable_snippets = true,
		enable_inlay_hints_params = true,
		enable_inlay_hints_default_params = true,
	},
})
vim.lsp.enable("ols")

--
-- PYTHON
--
local function get_python_path(workspace)
	if vim.env.VIRTUAL_ENV then
		return vim.env.VIRTUAL_ENV .. "/bin/python"
	end

	local paths = { "venv", ".venv", "env", ".env" }
	for _, v in ipairs(paths) do
		local python_path = workspace .. "/" .. v .. "/bin/python"
		if vim.fn.filereadable(python_path) == 1 then
			return python_path
		end
	end

	local poetry_venv = vim.fn.trim(vim.fn.system("poetry env info -p 2>/dev/null"))
	if vim.v.shell_error == 0 and poetry_venv ~= "" then
		return poetry_venv .. "/bin/python"
	end
	return vim.fn.exepath("python3") or vim.fn.exepath("python") or "python"
end
vim.lsp.config("pyright", {
	capabilities = vim.tbl_deep_extend("force", {}, capabilities, {}),
	cmd = { "pyright-langserver", "--stdio" },
	filetypes = { "python" },
	root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" },
	before_init = function(params, config)
		-- Files with no root (stdlib, typeshed stubs) get rootPath = vim.NIL,
		-- which is truthy in Lua, so check the type instead of using `or`.
		local workspace = type(params.rootPath) == "string" and params.rootPath or vim.fn.getcwd()
		config.settings.python.pythonPath = get_python_path(workspace)
	end,
	settings = {
		python = {
			analysis = {
				autoSearchPaths = true,
				diagnosticMode = "openFilesOnly",
				useLibraryCodeForTypes = true,
				typeCheckingMode = "off",
			},
		},
		pyright = {
			disableOrganizeImports = false,
		},
	},
})

--
-- lspAttach - start
--
vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
	callback = function(event)
		local map = function(keys, func, desc, mode)
			mode = mode or "n"
			vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
		end

		-- go to lib declaration
		map("gd", vim.lsp.buf.definition, "[G]oto [D]efinition")

		-- run action
		map("gra", vim.lsp.buf.code_action, "[G]oto Code [A]ction", { "n", "x" })

		-- rename declaration
		map("rn", vim.lsp.buf.rename, "[R]e[n]ame")

		-- open popup with lib doc
		--		map("K", vim.lsp.buf.hover, "Hover")
	end,
})
