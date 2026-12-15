local versions = require("settings.versions")
return {
	"TheNoeTrevino/haunt.nvim",
	commit = versions.haunt,
	-- default config: change to your liking, or remove it to use defaults
	---@class HauntConfig
	opts = {
		sign = "",
		sign_hl = "DiagnosticInfo",
		virt_text_hl = "HauntAnnotation", -- links to DiagnosticVirtualTextHint
		annotation_prefix = " 󰆉 ",
		annotation_suffix = "",
		line_hl = nil,
		virt_text_pos = "above",
		data_dir = nil,
		per_branch_bookmarks = true,
		picker = "auto", -- "auto", "snacks", "telescope", or "fzf"
		picker_keys = { -- picker agnostic, we got you covered
			delete = { key = "d", mode = { "n" } },
			edit_annotation = { key = "a", mode = { "n" } },
		},
	},
	-- recommended keymaps, with a helpful prefix alias
	init = function()
		local haunt = require("haunt.api")
		local haunt_picker = require("haunt.picker")
		local map = vim.keymap.set
		local prefix = "<leader>m"

		-- Mirrors haunt's own HEAD watcher (haunt/watcher.lua): libuv
		-- fs_event (inotify), debounced, reload on change. That watcher
		-- only targets <gitdir>/HEAD though, so external writes to the
		-- bookmarks file itself (e.g. scripts/scripts/haunt_agent) never
		-- trigger a reload without this.
		local bookmarks_watch_handle = nil ---@type uv.uv_fs_event_t?
		local bookmarks_watch_debounce = nil ---@type uv.uv_timer_t?

		local function stop_bookmarks_watcher()
			if bookmarks_watch_debounce and not bookmarks_watch_debounce:is_closing() then
				bookmarks_watch_debounce:stop()
				bookmarks_watch_debounce:close()
			end
			bookmarks_watch_debounce = nil

			if bookmarks_watch_handle and not bookmarks_watch_handle:is_closing() then
				bookmarks_watch_handle:stop()
				bookmarks_watch_handle:close()
			end
			bookmarks_watch_handle = nil
		end

		local function schedule_bookmarks_reload()
			if bookmarks_watch_debounce and not bookmarks_watch_debounce:is_closing() then
				bookmarks_watch_debounce:stop()
				bookmarks_watch_debounce:close()
			end
			bookmarks_watch_debounce = vim.uv.new_timer()
			if not bookmarks_watch_debounce then
				return
			end
			bookmarks_watch_debounce:start(
				200,
				0,
				vim.schedule_wrap(function()
					bookmarks_watch_debounce = nil
					require("haunt.api").reload()
				end)
			)
		end

		local function watch_bookmarks_dir(dir)
			stop_bookmarks_watcher()
			vim.fn.mkdir(dir, "p")

			local handle = vim.uv.new_fs_event()
			if not handle then
				return
			end

			-- Non-recursive: only care about files landing directly in
			-- this project's bookmarks dir, not subdirs.
			local ok = pcall(handle.start, handle, dir, {}, function(err, filename)
				if err or (filename and not filename:match("%.json$")) then
					return
				end
				schedule_bookmarks_reload()
			end)

			if ok then
				bookmarks_watch_handle = handle
			else
				handle:close()
			end
		end

		local function get_bookmark_root()
			local project_root = require("utils.project_resolver").get({ use_lsp = true, parents = 0 })

			if not project_root then
				return
			end
			local data_dir = vim.fn.stdpath("data") .. "/haunt/"
			local project_bookmarks = data_dir .. project_root .. "/bookmarks"

			vim.defer_fn(function()
				vim.notify("Bookmark directory: " .. project_bookmarks, vim.log.levels.INFO)
			end, 300)
			require("haunt.api").change_data_dir(project_bookmarks)
			watch_bookmarks_dir(project_bookmarks)
		end

		vim.api.nvim_create_autocmd({ "VimEnter", "DirChanged" }, {
			callback = get_bookmark_root,
		})

		-- annotate()'s own prompt is vim.fn.input(): single line, and it can't hold a
		-- real newline. Notes store line breaks as a literal "\n" (haunt/display.lua
		-- splits on it), so edit them as real lines in a popup and join on save.
		local function edit_annotation(append_ai)
			local hstore = require("haunt.store")
			local hutils = require("haunt.utils")

			local parent = vim.api.nvim_get_current_win()
			local bufnr = vim.api.nvim_get_current_buf()
			local line = vim.api.nvim_win_get_cursor(0)[1]
			local filepath = hutils.normalize_filepath(vim.api.nvim_buf_get_name(bufnr))
			local existing = hstore.get_bookmark_at_line(filepath, line)

			local note = existing and existing.note or ""

			local has_snacks, snacks = pcall(require, "snacks")
			if not has_snacks then
				-- Without a popup editor we're back to the single-line cmdline prompts
				if not append_ai then
					haunt.annotate()
					return
				end
				local addition = vim.fn.input({ prompt = " Append ai: " })
				if addition == "" then
					return
				end
				haunt.annotate((note ~= "" and (note .. "\\n") or "") .. "ai: " .. addition)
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

		-- annotations
		map("n", prefix .. "a", function()
			edit_annotation(false)
		end, { desc = "Annotate" })

		map("n", prefix .. "A", function()
			edit_annotation(true)
		end, { desc = "Append ai: line to annotation" })

		map("n", prefix .. "t", function()
			haunt.toggle_annotation()
		end, { desc = "Toggle annotation" })

		map("n", prefix .. "T", function()
			haunt.toggle_all_lines()
		end, { desc = "Toggle all annotations" })

		map("n", prefix .. "d", function()
			haunt.delete()
		end, { desc = "Delete bookmark" })

		map("n", prefix .. "C", function()
			haunt.clear_all()
		end, { desc = "Delete all bookmarks" })

		map("n", prefix .. "R", function()
			haunt.reload()
		end, { desc = "Reload bookmarks from disk" })

		-- move
		map("n", "[m", function()
			haunt.prev()
		end, { desc = "Previous bookmark" })

		map("n", "]m", function()
			haunt.next()
		end, { desc = "Next bookmark" })

		-- picker
		map("n", "<leader>fm", function()
			haunt_picker.show()
		end, { desc = "Find bookmarks" })

		-- quickfix
		map("n", prefix .. "q", function()
			haunt.to_quickfix()
		end, { desc = "Send Hauntings to QF Lix (buffer)" })

		map("n", prefix .. "Q", function()
			haunt.to_quickfix({ current_buffer = true })
		end, { desc = "Send Hauntings to QF Lix (all)" })

		-- yank
		map("n", prefix .. "y", function()
			haunt.yank_locations({ current_buffer = true })
		end, { desc = "Send Hauntings to Clipboard (buffer)" })

		map("n", prefix .. "Y", function()
			haunt.yank_locations()
		end, { desc = "Send Hauntings to Clipboard (all)" })
	end,
}
