local FALLBACK = "unokai"

-- Omarchy keeps the active theme under $XDG_STATE_HOME (older versions used
-- $XDG_CONFIG_HOME). Return the first "current" dir that holds a theme.
local function omarchy_current_dir()
	local state = vim.env.XDG_STATE_HOME or vim.fn.expand("~/.local/state")
	local config = vim.env.XDG_CONFIG_HOME or vim.fn.expand("~/.config")
	for _, base in ipairs({ state, config }) do
		local dir = base .. "/omarchy/current"
		if vim.uv.fs_stat(dir .. "/theme/neovim.lua") then
			return dir
		end
	end
end

-- Read the colorscheme name from the theme's LazyVim-style spec.
local function theme_colorscheme(dir)
	if not dir then
		return nil
	end
	local ok, specs = pcall(dofile, dir .. "/theme/neovim.lua")
	if not ok or type(specs) ~= "table" then
		return nil
	end
	for _, spec in ipairs(specs) do
		if type(spec) == "table" and spec[1] == "LazyVim/LazyVim" and spec.opts and spec.opts.colorscheme then
			return spec.opts.colorscheme
		end
	end
end

local function apply()
	local name = theme_colorscheme(omarchy_current_dir())
	-- vim.cmd.colorscheme(nil) does not fail (it just echoes the current
	-- name), so check for nil before trying.
	if not name or not pcall(vim.cmd.colorscheme, name) then
		vim.cmd.colorscheme(FALLBACK)
	end
end

apply()

-- Follow `omarchy theme set` live: watch the current dir for theme.name changes.
local dir = omarchy_current_dir()
if dir then
	local watcher = vim.uv.new_fs_event()
	local timer = vim.uv.new_timer()
	if watcher and timer then
		watcher:start(dir, {}, function(err, filename)
			if err or filename ~= "theme.name" then
				return
			end
			-- Debounce: the theme switch writes several files in a row.
			timer:stop()
			timer:start(300, 0, vim.schedule_wrap(apply))
		end)
		vim.api.nvim_create_autocmd("VimLeavePre", {
			callback = function()
				watcher:stop()
				timer:stop()
			end,
		})
	end
end
