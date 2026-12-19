-- nvim-treesitter `main` branch: the plugin now only installs parsers and
-- ships queries. Highlighting and indentation are driven natively via
-- vim.treesitter, wired up in the autocmd below.

local ok, ts = pcall(require, "nvim-treesitter")
if not ok then
	return
end

local ensure_installed = {
	"c",
	"zig",
	"bash",
	"markdown",
	"markdown_inline",
	"lua",
	"python",
	"typescript",
	"rust",
	"odin",
}

-- Install only the parsers we don't already have, so startup doesn't kick off
-- a recompile every time. install() compiles locally via the tree-sitter CLI.
local installed = {}
pcall(function()
	installed = require("nvim-treesitter.config").get_installed()
end)
local missing = vim.iter(ensure_installed)
	:filter(function(p)
		return not vim.tbl_contains(installed, p)
	end)
	:totable()
if #missing > 0 then
	ts.install(missing)
end

-- Enable tree-sitter per buffer. Replaces the old `highlight`/`indent` modules.
--
-- Use BufWinEnter, not FileType: starting on the FileType tick fails to attach
-- a highlighter for some parsers (python) — the buffer isn't settled in its
-- window yet and the start() races the parser load. BufWinEnter fires once the
-- buffer is displayed and works uniformly across filetypes.
vim.api.nvim_create_autocmd("BufWinEnter", {
	group = vim.api.nvim_create_augroup("treesitter-start", { clear = true }),
	callback = function()
		-- Defer briefly so the buffer/parser are settled before start(); an
		-- inline start still races the parser load for some filetypes (python).
		vim.defer_fn(function()
			local buf = vim.api.nvim_get_current_buf()
			local ft = vim.bo[buf].filetype
			if ft == "" or not vim.api.nvim_buf_is_valid(buf) or vim.treesitter.highlighter.active[buf] then
				return
			end

			-- No installed parser -> start() errors; pcall skips it.
			if not pcall(vim.treesitter.start, buf) then
				return
			end

			-- TS indentation for all except python, which keeps its native
			-- indent (the old config disabled TS indent for python).
			if ft ~= "python" then
				vim.bo[buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
			end
		end, 300)
	end,
})
