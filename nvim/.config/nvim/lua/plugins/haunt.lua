local versions = require("settings.versions")
return {
	"TheNoeTrevino/haunt.nvim",
	commit = versions.haunt,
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
	init = function()
		local haunt = require("haunt.api")
		local haunt_picker = require("haunt.picker")
		local sync = require("utils.haunt.sync")
		local editor = require("utils.haunt.editor")
		local map = vim.keymap.set
		local prefix = "<leader>m"

		-- Per-project bookmarks dir, watched for writes from outside nvim
		local function get_bookmark_root()
			local project_root = require("utils.project_resolver").get({ use_lsp = true, parents = 0 })
			if not project_root then
				return
			end

			local project_bookmarks = vim.fn.stdpath("data") .. "/haunt/" .. project_root .. "/bookmarks"
			vim.defer_fn(function()
				vim.notify("Bookmark directory: " .. project_bookmarks, vim.log.levels.INFO)
			end, 300)
			haunt.change_data_dir(project_bookmarks)
			sync.watch(project_bookmarks)
		end

		vim.api.nvim_create_autocmd({ "VimEnter", "DirChanged" }, {
			callback = get_bookmark_root,
		})

		sync.track_external_edits()
		require("utils.haunt.status").setup()

		-- annotations
		map("n", prefix .. "a", function()
			editor.edit(false)
		end, { desc = "Annotate" })

		map("n", prefix .. "A", function()
			editor.edit(true)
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
