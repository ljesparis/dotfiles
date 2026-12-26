-- Shared by the pyright config and the debugger, so both use the same interpreter.
local M = {}

function M.get_python_path(workspace)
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

return M
