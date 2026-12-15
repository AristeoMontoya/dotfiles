-- Keeps haunt bookmarks on the right lines when something else writes to
-- the bookmarks file or to the bookmarked source files (e.g. a coding agent,
-- see scripts/scripts/haunt_agent). haunt tracks lines with extmarks, which
-- know nothing about those external writes.
local M = {}

---@param bm Bookmark
---@param line number
---@param end_line number|nil
local function move(bm, line, end_line)
	local bufnr = vim.fn.bufnr(bm.file)
	local shown = bm.annotation_extmark_id ~= nil
	bm.line, bm.end_line = line, end_line
	require("haunt.display").render_bookmark(bufnr, bm, shown)
end

-- api.reload() rebuilds every extmark from the line numbers stored in the
-- JSON, which are only as fresh as the last save. Put the live positions back
-- afterwards: external writers only change notes, never lines.
function M.reload()
	local store = require("haunt.store")

	local live = {}
	for _, bm in ipairs(store.get_all_raw()) do
		if bm.extmark_id then
			live[bm.id] = { bm.line, bm.end_line }
		end
	end

	require("haunt.api").reload()

	local moved = false
	for _, bm in ipairs(store.get_all_raw()) do
		local pos = live[bm.id]
		if pos and (bm.line ~= pos[1] or bm.end_line ~= pos[2]) then
			move(bm, pos[1], pos[2])
			moved = true
		end
	end
	if moved then
		store.save()
	end
end

local watch_handle ---@type uv.uv_fs_event_t?
local watch_timer ---@type uv.uv_timer_t?

local function close(handle)
	if handle and not handle:is_closing() then
		handle:stop()
		handle:close()
	end
end

-- haunt's own watcher only targets <gitdir>/HEAD, so writes to the bookmarks
-- file itself never trigger a reload without this. libuv fs_event (inotify),
-- debounced.
---@param dir string
function M.watch(dir)
	close(watch_timer)
	close(watch_handle)
	watch_timer, watch_handle = nil, nil
	vim.fn.mkdir(dir, "p")

	local handle = vim.uv.new_fs_event()
	if not handle then
		return
	end

	-- Non-recursive: only files landing directly in this project's bookmarks dir
	local ok = pcall(handle.start, handle, dir, {}, function(err, filename)
		if err or (filename and not filename:match("%.json$")) then
			return
		end
		close(watch_timer)
		watch_timer = vim.uv.new_timer()
		if watch_timer then
			watch_timer:start(200, 0, vim.schedule_wrap(M.reload))
		end
	end)

	if ok then
		watch_handle = handle
	else
		handle:close()
	end
end

-- Maps a 1-based line of the old text to the new text, given the hunks of
-- vim.text.diff(result_type = "indices"): { start_a, count_a, start_b, count_b }.
-- For a pure insertion/deletion the start is the line *before* the change.
---@param hunks integer[][]
---@param line number
---@return number
local function map_line(hunks, line)
	local delta = 0
	for _, h in ipairs(hunks) do
		local start_a, count_a, start_b, count_b = h[1], h[2], h[3], h[4]
		if count_a == 0 then
			if start_a >= line then
				break
			end
			delta = delta + count_b
		elseif line > start_a + count_a - 1 then
			delta = delta + count_b - count_a
		elseif line >= start_a then
			-- Inside a changed block: land on its start
			return count_b > 0 and start_b or start_b + 1
		else
			break
		end
	end
	return line + delta
end
M._map_line = map_line

---@param bufnr number
---@param old string[]
---@param new string[]
local function remap(bufnr, old, new)
	local hunks = vim.text.diff(table.concat(old, "\n") .. "\n", table.concat(new, "\n") .. "\n", {
		result_type = "indices",
	})
	if #hunks == 0 then
		return
	end

	local store = require("haunt.store")
	local file = require("haunt.utils").normalize_filepath(vim.api.nvim_buf_get_name(bufnr))
	local last = vim.api.nvim_buf_line_count(bufnr)

	local moved = false
	-- get_all_raw() syncs from the extmarks, which still sit on the old rows
	for _, bm in ipairs(store.get_all_raw()) do
		if bm.file == file then
			local line = math.max(1, math.min(map_line(hunks, bm.line), last))
			local end_line = bm.end_line and math.min(map_line(hunks, bm.end_line), last)
			if end_line and end_line <= line then
				end_line = nil
			end
			if line ~= bm.line or end_line ~= bm.end_line then
				move(bm, line, end_line)
				moved = true
			end
		end
	end
	if moved then
		store.save()
	end
end

-- When a file changes on disk, Neovim reloads the buffer but leaves extmarks
-- on their old rows. A buffer is only auto-reloaded while unmodified, so its
-- extmarks still match the text as last read or written: diff that snapshot
-- against the new text and move the bookmarks through the changes.
function M.track_external_edits()
	local snapshots, previous = {}, {}
	local group = vim.api.nvim_create_augroup("HauntExternalEdits", { clear = true })

	vim.api.nvim_create_autocmd({ "BufReadPost", "BufWritePost" }, {
		group = group,
		callback = function(args)
			if vim.bo[args.buf].buftype ~= "" then
				return
			end
			-- On a reload BufReadPost fires before FileChangedShellPost
			previous[args.buf] = args.event == "BufReadPost" and snapshots[args.buf] or nil
			snapshots[args.buf] = vim.api.nvim_buf_get_lines(args.buf, 0, -1, false)
		end,
	})

	vim.api.nvim_create_autocmd("FileChangedShellPost", {
		group = group,
		callback = function(args)
			local old = previous[args.buf]
			previous[args.buf] = nil
			if old and snapshots[args.buf] then
				remap(args.buf, old, snapshots[args.buf])
			end
		end,
	})

	vim.api.nvim_create_autocmd({ "BufUnload", "BufWipeout" }, {
		group = group,
		callback = function(args)
			snapshots[args.buf], previous[args.buf] = nil, nil
		end,
	})
end

return M
