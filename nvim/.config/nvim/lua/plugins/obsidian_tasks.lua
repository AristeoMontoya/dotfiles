local versions = require("settings.versions")

return {
	"jjuchara/obsidian-tasks.nvim",
	commit = versions.obsidian_tasks,
	enabled = require("utils.config_manager").is_feature_enabled("notes"),
	-- Vaults come from obsidian.nvim's workspaces, so it has to be around
	dependencies = { "obsidian-nvim/obsidian.nvim" },
	cmd = { "ObsidianTasks", "ObsidianTasksCreate" },
	keys = {
		{ "<leader>nt", "<cmd>ObsidianTasks<cr>", desc = "Vault tasks" },
		{ "<leader>nT", "<cmd>ObsidianTasksCreate<cr>", desc = "Create vault task" },
	},
	opts = function()
		local config_manager = require("utils.config_manager")
		local workspaces = config_manager.get_local_plugin_config("obsidian").workspaces or {}
		-- The plugin requires a writable file (it must already exist), so there's no way to leave it
		-- unset. Override per computer in lua/user/overrides/plugins/obsidian_tasks.lua
		local todo_file = config_manager.get_local_plugin_config("obsidian_tasks").todo_file or "Tasks.md"

		-- One repository per vault, collecting every checkbox in it. New tasks are appended to todo_file
		local repositories = {}
		for _, workspace in ipairs(workspaces) do
			table.insert(repositories, {
				name = workspace.name,
				vault = workspace.path,
				todo_file = todo_file,
				sources = { { glob = "**/*.md" } },
			})
		end

		return {
			repositories = repositories,
			-- <leader>t is the test group, keys above replace the global mappings
			mappings = { open = false, create = false },
		}
	end,
	config = function(_, opts)
		if #opts.repositories == 0 then
			return
		end
		require("obsidian-tasks").setup(opts)

		-- The group name for untagged tasks is hardcoded in Russian (ui.lua) with no option
		local grouping = require("obsidian-tasks.grouping")
		local group = grouping.group
		grouping.group = function(tasks, label, ...)
			if label == "Без тегов" then
				label = "Sin etiquetas"
			end
			return group(tasks, label, ...)
		end
	end,
}
