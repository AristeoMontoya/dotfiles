local M = {}

-- annotate()'s own prompt is vim.fn.input(): single line, and it can't hold a
-- real newline. Notes store line breaks as a literal "\n" (haunt/display.lua
-- splits on it), so edit them as real lines in a popup and join on save.
---@param append_ai boolean Start a fresh "ai: " line instead of editing as is
function M.edit(append_ai)
	local haunt = require("haunt.api")
	local parent = vim.api.nvim_get_current_win()
	local bufnr = vim.api.nvim_get_current_buf()
	local line = vim.api.nvim_win_get_cursor(0)[1]
	local filepath = require("haunt.utils").normalize_filepath(vim.api.nvim_buf_get_name(bufnr))
	local existing = require("haunt.store").get_bookmark_at_line(filepath, line)
	local note = existing and existing.note or ""

	local has_snacks, snacks = pcall(require, "snacks")
	if not has_snacks then
		-- Without a popup editor we're back to the single-line cmdline prompts
		if not append_ai then
			haunt.annotate()
			return
		end
		local addition = vim.fn.input({ prompt = " Append ai: " })
		if addition ~= "" then
			haunt.annotate((note ~= "" and (note .. "\\n") or "") .. "ai: " .. addition)
		end
		return
	end

	local lines = note == "" and {} or vim.split((note:gsub("\\n", "\n")), "\n", { plain = true })
	if append_ai or #lines == 0 then
		table.insert(lines, append_ai and "ai: " or "")
	end

	local function save(self)
		local edited = vim.api.nvim_buf_get_lines(self.buf, 0, -1, false)
		while #edited > 0 and vim.trim(edited[#edited]) == "" do
			table.remove(edited)
		end
		vim.cmd.stopinsert()
		self:close()
		if #edited == 0 then
			return
		end
		if vim.api.nvim_win_is_valid(parent) then
			vim.api.nvim_set_current_win(parent)
		end
		haunt.annotate(table.concat(edited, "\\n"))
	end

	snacks.win({
		text = lines,
		title = " Annotation ",
		title_pos = "center",
		footer = " <C-s> save  <Esc> cancel ",
		footer_pos = "center",
		border = "rounded",
		width = 0.5,
		height = math.max(5, math.min(#lines + 2, math.floor(vim.o.lines * 0.6))),
		wo = { wrap = true, linebreak = true },
		keys = {
			["<C-s>"] = { save, mode = { "n", "i" }, desc = "Save annotation" },
			["<CR>"] = { save, mode = "n", desc = "Save annotation" },
			["<Esc>"] = { "close", mode = "n" },
			["q"] = "close",
		},
		on_win = function(self)
			vim.api.nvim_win_set_cursor(self.win, { #lines, #lines[#lines] })
			vim.cmd.startinsert({ bang = true })
		end,
	})
end

return M
