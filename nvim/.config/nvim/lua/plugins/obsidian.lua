return {
	"obsidian-nvim/obsidian.nvim",
	commit = require("settings.versions").obsidian,
	enabled = require("utils.config_manager").is_feature_enabled("notes"),
	ft = "markdown",
	-- With legacy_commands disabled, `:Obsidian` is the only command exposed
	cmd = "Obsidian",
	opts = function()
		local config_manager = require("utils.config_manager")

		---@module 'obsidian'
		---@type obsidian.config
		local opts = {
			picker = { name = "snacks.picker" },
			legacy_commands = false,
			-- Lets quick_switch match notes by alias
			cache = { enabled = true },
			-- Its conceal marks on bullets/checkboxes clash with render-markdown's, which already draws them.
			-- vim.NIL is how obsidian.nvim removes a default
			ui = { bullets = vim.NIL, checkboxes = vim.NIL },
			-- The managed frontmatter always adds an `id`, so don't let the plugin write it
			frontmatter = { enabled = false },
			callbacks = {
				-- Buffer-local so it only shadows the global <leader>ff inside vault notes
				enter_note = function(note)
					vim.keymap.set("n", "<leader>ff", "<cmd>Obsidian quick_switch<cr>", {
						buffer = note.bufnr,
						desc = "Obsidian quick switch",
					})
				end,
			},
			templates = {
				substitutions = {
					-- {{localized_date}} or {{localized_date:<strftime format>}}, names follow LC_TIME
					localized_date = function(_, suffix)
						local format = suffix ~= nil and suffix ~= "" and suffix or "%A %-d de %B - %I:%M %p"
						-- %p is empty in es_* locales
						local meridiem = tonumber(os.date("%H")) < 12 and "AM" or "PM"
						return os.date((format:gsub("%%p", meridiem)))
					end,
				},
			},
			workspaces = {
			-- Empty. Intended to be defined in local overrides
			},
		}

		local obsidian_overrides = config_manager.get_local_plugin_config("obsidian")

		-- Merging tables, user overrides win
		return vim.tbl_deep_extend("force", opts, obsidian_overrides)
	end,
}
