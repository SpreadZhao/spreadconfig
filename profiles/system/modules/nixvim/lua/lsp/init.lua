local M = {}

-- Upstream root callbacks or function cmd launchers invoke these executables.
local prerequisites = {
	gopls = { "go" },
	rust_analyzer = { "cargo" },
	yamlls = { "yaml-language-server" },
}

function M.available(name)
	local config = vim.lsp.config[name]
	local command = config and config.cmd
	if type(command) == "table" then
		if vim.fn.executable(command[1]) ~= 1 then
			return false
		end
	elseif type(command) ~= "function" or not prerequisites[name] then
		return false
	end
	for _, executable in ipairs(prerequisites[name] or {}) do
		if vim.fn.executable(executable) ~= 1 then
			return false
		end
	end
	return true
end

function M.enable(names)
	vim.diagnostic.config({
		severity_sort = true,
		float = { border = "rounded", source = "if_many" },
		underline = { severity = vim.diagnostic.severity.ERROR },
		signs = vim.g.have_nerd_font and {
			text = {
				[vim.diagnostic.severity.ERROR] = "󰅚 ",
				[vim.diagnostic.severity.WARN] = "󰀪 ",
				[vim.diagnostic.severity.INFO] = "󰋽 ",
				[vim.diagnostic.severity.HINT] = "󰌶 ",
			},
		} or {},
		virtual_text = {
			source = "if_many",
			spacing = 2,
		},
	})
	for _, name in ipairs(names) do
		if M.available(name) then
			vim.lsp.enable(name)
		end
	end
end

return M
