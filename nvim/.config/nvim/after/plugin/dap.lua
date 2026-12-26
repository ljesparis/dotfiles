local dap = require("dap")
local mason_bin = vim.fn.stdpath("data") .. "/mason/bin/"

--
-- Adapters (installed by mason on first launch)
--
vim.api.nvim_create_autocmd("VimEnter", {
	group = vim.api.nvim_create_augroup("dap-install", { clear = true }),
	callback = function()
		local registry = require("mason-registry")
		local missing = vim.iter({ "codelldb", "debugpy" })
			:filter(function(name)
				return not registry.is_installed(name)
			end)
			:totable()
		if #missing == 0 then
			return
		end
		registry.refresh(vim.schedule_wrap(function()
			for _, name in ipairs(missing) do
				local ok, pkg = pcall(registry.get_package, name)
				if ok and not pkg:is_installing() then
					pkg:install()
				end
			end
		end))
	end,
})

dap.adapters.codelldb = {
	type = "executable",
	command = mason_bin .. "codelldb",
}

dap.adapters.python = {
	type = "executable",
	command = mason_bin .. "debugpy-adapter",
	-- Lets the adapter find the source when the program changes directory.
	options = { source_filetype = "python" },
}

--
-- Builds. nvim-dap evaluates `program` inside a coroutine, so these can wait
-- for the compiler without freezing the editor. On failure the compiler output
-- is shown and the session is aborted.
--
local function build(cmd, cwd)
	local co = assert(coroutine.running())
	vim.cmd("silent! wall")
	vim.notify("Building: " .. table.concat(cmd, " "))
	vim.system(cmd, { cwd = cwd, text = true }, function(result)
		vim.schedule(function()
			coroutine.resume(co, result)
		end)
	end)
	local result = coroutine.yield()
	if result.code ~= 0 then
		vim.notify("Build failed\n" .. result.stderr .. result.stdout, vim.log.levels.ERROR)
		return false
	end
	return true
end

-- Binaries go to the cache dir, so they never end up in the project.
local function output_path(source)
	local dir = vim.fn.stdpath("cache") .. "/dap"
	vim.fn.mkdir(dir, "p")
	return ("%s/%s-%s"):format(dir, vim.fn.fnamemodify(source, ":t:r"), vim.fn.sha256(source):sub(1, 8))
end

local function pick_executable(path)
	return require("dap.utils").pick_file({ executables = true, path = path })
end

-- Compile only the current file.
local function build_c(compiler)
	return function()
		local file = vim.api.nvim_buf_get_name(0)
		local out = output_path(file)
		return build({ compiler, "-g", "-O0", file, "-o", out, "-lm" }) and out or dap.ABORT
	end
end

-- An Odin package is a directory, so build the one holding the current file.
local function build_odin()
	local dir = vim.fs.dirname(vim.api.nvim_buf_get_name(0))
	local out = output_path(dir)
	-- Run from the project root, where relative -collection paths usually start.
	local root = vim.fs.root(0, { "ols.json", ".git" }) or dir
	return build({ "odin", "build", dir, "-debug", "-out:" .. out }, root) and out or dap.ABORT
end

-- `zig build` when there is a build.zig, otherwise just the current file.
--
-- LLDB can't read variables from Zig's own backend (the default for Debug on
-- x86_64 Linux), so LLVM is needed. A project has to ask for it in build.zig:
-- `.use_llvm = true` in addExecutable.
local function build_zig()
	local file = vim.api.nvim_buf_get_name(0)
	local root = vim.fs.root(0, "build.zig")
	if not root then
		local out = output_path(file)
		return build({ "zig", "build-exe", file, "-ODebug", "-fllvm", "-femit-bin=" .. out }) and out or dap.ABORT
	end
	if not build({ "zig", "build" }, root) then
		return dap.ABORT
	end
	local bin = root .. "/zig-out/bin"
	local files = vim.fn.glob(bin .. "/*", true, true)
	if #files == 1 then
		return files[1]
	end
	return pick_executable(bin)
end

--
-- Configurations
--
local function ask_args()
	return require("dap.utils").splitstr(vim.fn.input("Arguments: "))
end

local function native(build_program)
	local function launch(name, program, args)
		return {
			name = name,
			type = "codelldb",
			request = "launch",
			program = program,
			args = args,
			cwd = "${workspaceFolder}",
			stopOnEntry = false,
		}
	end
	return {
		launch("Build and debug", build_program),
		launch("Build and debug with arguments", build_program, ask_args),
		launch("Pick an executable", pick_executable),
		launch("Pick an executable with arguments", pick_executable, ask_args),
	}
end

dap.configurations.c = native(build_c("clang"))
dap.configurations.cpp = native(build_c("clang++"))
dap.configurations.odin = native(build_odin)
dap.configurations.zig = native(build_zig)

local function python(name, args)
	return {
		name = name,
		type = "python",
		request = "launch",
		program = "${file}",
		args = args,
		cwd = "${workspaceFolder}",
		console = "integratedTerminal",
		-- Runs the program with the project's venv; debugpy itself lives in mason.
		pythonPath = function()
			local root = vim.fs.root(0, { "pyproject.toml", "setup.py", "requirements.txt", ".git" })
			return require("ljesparis.python").get_python_path(root or vim.fn.getcwd())
		end,
	}
end

dap.configurations.python = {
	python("Debug file"),
	python("Debug file with arguments", ask_args),
}

--
-- UI
--
local dap_view = require("dap-view")
dap_view.setup({
	-- Open with the session. On exit keep the terminal to read the output.
	auto_toggle = "keep_terminal",
	winbar = { default_section = "scopes" },
	virtual_text = { enabled = true, position = "eol" },
})

vim.fn.sign_define("DapBreakpoint", { text = "●", texthl = "DiagnosticError" })
vim.fn.sign_define("DapBreakpointCondition", { text = "◆", texthl = "DiagnosticWarn" })
vim.fn.sign_define("DapBreakpointRejected", { text = "○", texthl = "DiagnosticHint" })
vim.fn.sign_define("DapLogPoint", { text = "◆", texthl = "DiagnosticInfo" })
vim.fn.sign_define("DapStopped", { text = "▶", texthl = "DiagnosticOk", linehl = "Visual" })

--
-- Keymaps
--
local function map(keys, func, desc)
	vim.keymap.set("n", keys, func, { desc = "Debug: " .. desc })
end

map("<F5>", dap.continue, "start / continue")
map("<F10>", dap.step_over, "step over")
map("<F11>", dap.step_into, "step into")
map("<F12>", dap.step_out, "step out")
map("<leader>db", dap.toggle_breakpoint, "toggle breakpoint")
map("<leader>dB", function()
	local condition = vim.fn.input("Condition: ")
	if condition ~= "" then
		dap.set_breakpoint(condition)
	end
end, "conditional breakpoint")
map("<leader>dc", dap.run_to_cursor, "run to cursor")
map("<leader>dl", dap.run_last, "run last")
map("<leader>dq", dap.terminate, "terminate")
map("<leader>du", dap_view.toggle, "toggle the view")
map("<leader>dw", dap_view.add_expr, "watch expression")
map("<leader>dh", dap_view.hover, "inspect value")
