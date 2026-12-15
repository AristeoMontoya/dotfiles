-- Colors the line number of bookmarks that follow the agent protocol (see
-- scripts/scripts/haunt_agent): pending = the last "ai:" line has no "agent:"
-- line after it, answered = it does.
local M = {}

local ns = vim.api.nvim_create_namespace("haunt_status")

local function note_status(note)
	local last_ai, last_agent = 0, 0
	for i, l in ipairs(vim.split((note or ""):gsub("\\n", "\n"), "\n", { plain = true })) do
		l = vim.trim(l)
		if vim.startswith(l, "ai:") then
			last_ai = i
		elseif vim.startswith(l, "agent:") then
			last_agent = i
		end
	end
	if last_ai == 0 then
		return nil
	end
	return last_ai > last_agent and "HauntPending" or "HauntAnswered"
end

local function refresh()
	local store = require("haunt.store")
	local display = require("haunt.display")

	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_is_loaded(buf) then
			vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
		end
	end

	for _, bm in ipairs(store.get_all_raw()) do
		local hl = note_status(bm.note)
		local buf = vim.fn.bufnr(bm.file)
		if hl and buf ~= -1 and vim.api.nvim_buf_is_loaded(buf) then
			local line = bm.extmark_id and display.get_extmark_line(buf, bm.extmark_id) or bm.line
			if line then
				pcall(vim.api.nvim_buf_set_extmark, buf, ns, line - 1, 0, { number_hl_group = hl })
			end
		end
	end
end

function M.setup()
	vim.api.nvim_set_hl(0, "HauntPending", { link = "DiagnosticWarn", default = true })
	vim.api.nvim_set_hl(0, "HauntAnswered", { link = "DiagnosticOk", default = true })

	local hooks = require("haunt.hooks")
	for _, event in ipairs({ "create", "update", "delete", "restore", "reload", "clear" }) do
		-- Deferred: hook callbacks fire mid-operation, before extmarks settle
		hooks["on_" .. event](function()
			vim.schedule(refresh)
		end)
	end
end

return M
