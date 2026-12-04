local versions = require("settings.versions")
return {
	"folke/snacks.nvim",
	commit = versions.snacks,
	-- priority = 1000,
	lazy = false,
	dependencies = {
		{ "folke/todo-comments.nvim", commit = versions.todo, opts = {} },
	},
	opts = function()
		local hl_status, set_highlights = pcall(require, "utils.register_highlights")
		if not hl_status then
			return
		end

		set_highlights({
			{ group = "SnacksIndentScope", value = { fg = "#E5C07B" } },
			{ group = "SnacksPickerComment", value = { link = "Keyword" } },
		})
		return {
			-- your configuration comes here
			-- or leave it empty to use the default settings
			-- refer to the configuration section below
			bigfile = { enabled = false },
			dashboard = { enabled = false },
			explorer = { enabled = false },
			indent = {
				enabled = true,
				hl = "SnacksIndent",
				priority = 1,
				animate = {
					enabled = false,
				},
				scope = {
					enabled = true,
					underline = false,
				},
			},
			image = {
				enabled = true,
				-- snacks marks zellij as unsupported; zellij has no unicode placeholders yet
				-- (zellij PR #5878), so skip inline and show images in a float instead
				force = true,
				doc = { inline = false, float = true },
				-- Obsidian embeds (![[name.png]]) are resolved by name across the vault, which
				-- snacks can't do on its own. Nil when obsidian.nvim isn't loaded or the file
				-- isn't a note, so snacks falls back to its default resolution.
				resolve = function(file, src)
					local loaded, api = pcall(require, "obsidian.api")
					if not loaded or not api.path_is_note(file) then
						return nil
					end

					-- `_resolve` is private and searches the whole vault; the public alias only
					-- returns the configured attachments folder.
					local found, attachment = pcall(require, "obsidian.attachment")
					if found then
						local ok, path = pcall(attachment._resolve, src, { filename = file })
						if ok and path then
							return path
						end
					end
					return api.resolve_attachment_path(src, file)
				end,
			},
			input = { enabled = true },
			picker = {
				enabled = true,
				exclude = {
					"vendor",
					"*.class",
				},
				prompt = " ",
				sources = {},
				focus = "input",
				layout = {
					cycle = true,
					--- Use the default layout or vertical if the window is too narrow
					preset = function()
						return vim.o.columns >= 120 and "default" or "vertical"
					end,
				},
				---@class snacks.picker.matcher.Config
				matcher = {
					fuzzy = true, -- use fuzzy matching
					smartcase = true, -- use smartcase
					ignorecase = true, -- use ignorecase
					sort_empty = false, -- sort results when the search string is empty
					filename_bonus = true, -- give bonus for matching file names (last part of the path)
					file_pos = true, -- support patterns like `file:line:col` and `file:line`
					-- the bonusses below, possibly require string concatenation and path normalization,
					-- so this can have a performance impact for large lists and increase memory usage
					cwd_bonus = false, -- give bonus for matching files in the cwd
					frecency = true, -- frecency bonus
					history_bonus = false, -- give more weight to chronological order
				},
				sort = {
					-- default sort is by score, text length and index
					fields = { "score:desc", "#text", "idx" },
				},
				ui_select = true, -- replace `vim.ui.select` with the snacks picker
				---@class snacks.picker.formatters.Config
				formatters = {
					text = {
						ft = nil, ---@type string? filetype for highlighting
					},
					file = {
						filename_first = false, -- display filename before the file path
						truncate = 40, -- truncate the file path to (roughly) this length
						filename_only = false, -- only show the filename
						icon_width = 2, -- width of the icon (in characters)
						git_status_hl = true, -- use the git status highlight group for the filename
					},
					selected = {
						show_always = false, -- only show the selected column when there are multiple selections
						unselected = true, -- use the unselected icon for unselected items
					},
					severity = {
						icons = true, -- show severity icons
						level = false, -- show severity level
						---@type "left"|"right"
						pos = "left", -- position of the diagnostics
					},
				},
				---@class snacks.picker.previewers.Config
				previewers = {
					diff = {
						builtin = true, -- use Neovim for previewing diffs (true) or use an external tool (false)
						cmd = { "delta" }, -- example to show a diff with delta
					},
					git = {
						builtin = true, -- use Neovim for previewing git output (true) or use git (false)
						args = {}, -- additional arguments passed to the git command. Useful to set pager options usin `-c ...`
					},
					file = {
						max_size = 1024 * 1024, -- 1MB
						max_line_length = 500, -- max line length
						ft = nil, ---@type string? filetype for highlighting. Use `nil` for auto detect
					},
					man_pager = nil, ---@type string? MANPAGER env to use for `man` preview
				},
				jump = {
					jumplist = true, -- save the current position in the jumplist
					tagstack = false, -- save the current position in the tagstack
					reuse_win = true, -- reuse an existing window if the buffer is already open
					close = true, -- close the picker when jumping/editing to a location (defaults to true)
					match = false, -- jump to the first match position. (useful for `lines`)
				},
				toggles = {
					follow = "f",
					hidden = "h",
					ignored = "i",
					modified = "m",
					regex = { icon = "R", value = false },
				},
				win = {
					-- input window
					input = {
						keys = {
							-- to close the picker on ESC instead of going to normal mode,
							-- add the following keymap to your config
							-- ["<Esc>"] = { "close", mode = { "n", "i" } },
							["/"] = "toggle_focus",
							["<C-Down>"] = { "history_forward", mode = { "i", "n" } },
							["<C-Up>"] = { "history_back", mode = { "i", "n" } },
							["<C-w>"] = { "<c-s-w>", mode = { "i" }, expr = true, desc = "delete word" },
							["<CR>"] = { "confirm", mode = { "n", "i" } },
							["<Down>"] = { "list_down", mode = { "i", "n" } },
							["<Esc>"] = "cancel",
							["<S-CR>"] = { { "pick_win", "jump" }, mode = { "n", "i" } },
							["<S-Tab>"] = { "select_and_prev", mode = { "i", "n" } },
							["<Tab>"] = { "select_and_next", mode = { "i", "n" } },
							["<Up>"] = { "list_up", mode = { "i", "n" } },
							["<a-d>"] = { "inspect", mode = { "n", "i" } },
							["<a-f>"] = { "toggle_follow", mode = { "i", "n" } },
							["<a-h>"] = { "toggle_hidden", mode = { "i", "n" } },
							["<a-i>"] = { "toggle_ignored", mode = { "i", "n" } },
							["<a-m>"] = { "toggle_maximize", mode = { "i", "n" } },
							["<a-p>"] = { "toggle_preview", mode = { "i", "n" } },
							["<a-w>"] = { "cycle_win", mode = { "i", "n" } },
							["<c-a>"] = { "select_all", mode = { "n", "i" } },
							["<C-c>"] = { "bufdelete", mode = { "n", "i" } },
							["<c-b>"] = { "preview_scroll_up", mode = { "i", "n" } },
							["<c-d>"] = { "list_scroll_down", mode = { "i", "n" } },
							["<c-f>"] = { "preview_scroll_down", mode = { "i", "n" } },
							["<c-g>"] = { "toggle_live", mode = { "i", "n" } },
							["<c-j>"] = { "list_down", mode = { "i", "n" } },
							["<c-k>"] = { "list_up", mode = { "i", "n" } },
							["<c-n>"] = { "list_down", mode = { "i", "n" } },
							["<c-p>"] = { "list_up", mode = { "i", "n" } },
							["<c-q>"] = { "qflist", mode = { "i", "n" } },
							["<c-s>"] = { "edit_split", mode = { "i", "n" } },
							["<c-t>"] = { "tab", mode = { "n", "i" } },
							["<c-u>"] = { "list_scroll_up", mode = { "i", "n" } },
							["<c-v>"] = { "edit_vsplit", mode = { "i", "n" } },
							["<c-r>#"] = { "insert_alt", mode = "i" },
							["<c-r>%"] = { "insert_filename", mode = "i" },
							["<c-r><c-a>"] = { "insert_cWORD", mode = "i" },
							["<c-r><c-f>"] = { "insert_file", mode = "i" },
							["<c-r><c-l>"] = { "insert_line", mode = "i" },
							["<c-r><c-p>"] = { "insert_file_full", mode = "i" },
							["<c-r><c-w>"] = { "insert_cword", mode = "i" },
							["<c-w>H"] = "layout_left",
							["<c-w>J"] = "layout_bottom",
							["<c-w>K"] = "layout_top",
							["<c-w>L"] = "layout_right",
							["?"] = "toggle_help_input",
							["G"] = "list_bottom",
							["gg"] = "list_top",
							["j"] = "list_down",
							["k"] = "list_up",
							["q"] = "close",
						},
						b = {
							minipairs_disable = true,
						},
					},
					-- result list window
					list = {
						keys = {
							["/"] = "toggle_focus",
							["<2-LeftMouse>"] = "confirm",
							["<CR>"] = "confirm",
							["<Down>"] = "list_down",
							["<Esc>"] = "cancel",
							["<S-CR>"] = { { "pick_win", "jump" } },
							["<S-Tab>"] = { "select_and_prev", mode = { "n", "x" } },
							["<Tab>"] = { "select_and_next", mode = { "n", "x" } },
							["<Up>"] = "list_up",
							["<a-d>"] = "inspect",
							["<a-f>"] = "toggle_follow",
							["<a-h>"] = "toggle_hidden",
							["<a-i>"] = "toggle_ignored",
							["<a-m>"] = "toggle_maximize",
							["<a-p>"] = "toggle_preview",
							["<a-w>"] = "cycle_win",
							["<c-a>"] = "select_all",
							["dd"] = { "bufdelete", mode = { "n", "i" } },
							["<c-b>"] = "preview_scroll_up",
							["<c-d>"] = "list_scroll_down",
							["<c-f>"] = "preview_scroll_down",
							["<c-j>"] = "list_down",
							["<c-k>"] = "list_up",
							["<c-n>"] = "list_down",
							["<c-p>"] = "list_up",
							["<c-q>"] = "qflist",
							["<c-s>"] = "edit_split",
							["<c-t>"] = "tab",
							["<c-u>"] = "list_scroll_up",
							["<c-v>"] = "edit_vsplit",
							["<c-w>H"] = "layout_left",
							["<c-w>J"] = "layout_bottom",
							["<c-w>K"] = "layout_top",
							["<c-w>L"] = "layout_right",
							["?"] = "toggle_help_list",
							["G"] = "list_bottom",
							["gg"] = "list_top",
							["i"] = "focus_input",
							["j"] = "list_down",
							["k"] = "list_up",
							["q"] = "close",
							["zb"] = "list_scroll_bottom",
							["zt"] = "list_scroll_top",
							["zz"] = "list_scroll_center",
						},
						wo = {
							conceallevel = 2,
							concealcursor = "nvc",
						},
					},
					-- preview window
					preview = {
						keys = {
							["<Esc>"] = "cancel",
							["q"] = "close",
							["i"] = "focus_input",
							["<a-w>"] = "cycle_win",
						},
					},
				},
				---@class snacks.picker.icons
				icons = {
					files = {
						enabled = true, -- show file icons
						dir = "󰉋 ",
						dir_open = "󰝰 ",
						file = "󰈔 ",
					},
					keymaps = {
						nowait = "󰓅 ",
					},
					tree = {
						vertical = "│ ",
						middle = "├╴",
						last = "└╴",
					},
					undo = {
						saved = " ",
					},
					ui = {
						live = "󰐰 ",
						hidden = "h",
						ignored = "i",
						follow = "f",
						selected = "● ",
						unselected = "○ ",
						-- selected = " ",
					},
					git = {
						enabled = true, -- show git icons
						commit = "󰜘 ", -- used by git log
						staged = "●", -- staged changes. always overrides the type icons
						added = "",
						deleted = "",
						ignored = " ",
						modified = "○",
						renamed = "",
						unmerged = " ",
						untracked = "?",
					},
					diagnostics = {
						Error = " ",
						Warn = " ",
						Hint = " ",
						Info = " ",
					},
					lsp = {
						unavailable = "",
						enabled = " ",
						disabled = " ",
						attached = "󰖩 ",
					},
					kinds = {
						Array = " ",
						Boolean = "󰨙 ",
						Class = " ",
						Color = " ",
						Control = " ",
						Collapsed = " ",
						Constant = "󰏿 ",
						Constructor = " ",
						Copilot = " ",
						Enum = " ",
						EnumMember = " ",
						Event = " ",
						Field = " ",
						File = " ",
						Folder = " ",
						Function = "󰊕 ",
						Interface = " ",
						Key = " ",
						Keyword = " ",
						Method = "󰊕 ",
						Module = " ",
						Namespace = "󰦮 ",
						Null = " ",
						Number = "󰎠 ",
						Object = " ",
						Operator = " ",
						Package = " ",
						Property = " ",
						Reference = " ",
						Snippet = "󱄽 ",
						String = " ",
						Struct = "󰆼 ",
						Text = " ",
						TypeParameter = " ",
						Unit = " ",
						Unknown = " ",
						Value = " ",
						Variable = "󰀫 ",
					},
				},
				---@class snacks.picker.db.Config
				db = {
					-- path to the sqlite3 library
					-- If not set, it will try to load the library by name.
					-- On Windows it will download the library from the internet.
					sqlite3_path = nil, ---@type string?
				},
				---@class snacks.picker.debug
				debug = {
					scores = false, -- show scores in the list
					leaks = false, -- show when pickers don't get garbage collected
					explorer = false, -- show explorer debug info
					files = false, -- show file debug info
					grep = false, -- show file debug info
					proc = false, -- show proc debug info
					extmarks = false, -- show extmarks errors
				},
			},
			notifier = { enabled = true },
			quickfile = { enabled = false },
			scope = { enabled = false },
			scroll = { enabled = false },
			statuscolumn = { enabled = false },
			words = { enabled = false },
			bufdelete = { enabled = true },
		}
	end,
	keys = function()
		-- I'm using snacks.picker directly so it basically depends on it
		local workspace_manager = require("utils.workspace_manager")

		return {
			{
				"<leader>ff",
				mode = { "n", "o" },
				function()
					require("snacks").picker.files({ follow = true })
				end,
				desc = "Find files",
			},
			{
				"<leader>fg",
				mode = { "n", "o" },
				function()
					require("snacks").picker.grep({ follow = true })
				end,
				desc = "Live grep",
			},
			{
				"<leader>fb",
				function()
					Snacks.picker.buffers()
				end,
				desc = "Buffers",
			},
			{
				"<leader>fh",
				mode = { "n", "o" },
				function()
					Snacks.picker.help()
				end,
				desc = "Find help",
			},
			{
				"<leader>fc",
				mode = { "n", "o" },
				function()
					Snacks.picker.commands()
				end,
				desc = "Find commands",
			},
			{
				"<leader>ft",
				function()
					Snacks.picker.todo_comments()
				end,
				desc = "Find ToDo's",
			},
			{
				"<leader>bk",
				function()
					Snacks.bufdelete.delete()
				end,
				desc = "Close buffer",
			},
			{
				"<leader>wo",
				workspace_manager.open_workspace,
				desc = "Open workspace",
			},
			{
				"<leader>wa",
				workspace_manager.add_folder,
				desc = "Add directory to current workspace",
			},
			{
				"<leader>wn",
				workspace_manager.create_workspace,
				desc = "Create a new workspace",
			},
			{
				"<leader>wd",
				workspace_manager.delete_workspace,
				desc = "Delete current workspace",
			},
		}
	end,
}
