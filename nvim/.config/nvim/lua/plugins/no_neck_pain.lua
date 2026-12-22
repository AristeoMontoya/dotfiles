local versions = require("settings.versions")

return {
	"shortcuts/no-neck-pain.nvim",
	commit = versions.no_neck_pain,
	cmd = "NoNeckPain",
	keys = {
		{ "<leader>nn", "<cmd>NoNeckPain<cr>", desc = "Toggle centered buffer" },
	},
	opts = {
		-- Width of the centered window; the rest of the screen becomes blank side buffers
		width = 100,
	},
}
